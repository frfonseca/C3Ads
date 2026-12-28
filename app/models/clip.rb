# Um corte sugerido: unidade de aprovação e publicação no canal de cortes.
#
# A state machine copia a invariante de Post: nada chega a published sem
# aprovação humana registrada. Crédito (nome do canal e link do original) é
# obrigatório e não substitui SourceAuthorization.
class Clip < ApplicationRecord
  include AASM

  FORMATS = %w[short regular].freeze
  SHORT_MAX_SECONDS = 60
  REGULAR_MIN_SECONDS = 60
  REGULAR_MAX_SECONDS = 180

  belongs_to :project
  belongs_to :source_video
  belongs_to :source_authorization
  belongs_to :youtube_channel, optional: true
  belongs_to :preview_asset, class_name: "Asset", optional: true
  has_many :clip_publish_attempts, dependent: :destroy

  attribute :generation_meta, ActiveRecord::Type::Json.new, default: -> { {} }

  validates :format, inclusion: { in: FORMATS }
  validates :start_seconds, :end_seconds, :duration_seconds, presence: true
  validate :cut_within_format
  validate :cut_within_source
  validate :credit_must_remain, if: :credit_required?

  scope :pending_review, -> { where(state: "pending_review") }
  scope :publishable, -> { where(state: "scheduled") }

  aasm column: :state do
    state :draft, initial: true
    state :generating, :pending_review, :approved, :scheduled,
          :publishing, :published, :rejected, :canceled, :failed

    event :start_generation do
      transitions from: [ :draft, :pending_review ], to: :generating
    end

    event :finish_generation do
      transitions from: :generating, to: :pending_review, guard: :preview_ready?
    end

    event :fail_generation do
      transitions from: :generating, to: :failed
    end

    event :approve do
      transitions from: :pending_review, to: :approved, guard: :approvable?
    end

    event :reject do
      transitions from: [ :pending_review, :approved ], to: :rejected
    end

    event :schedule do
      transitions from: :approved, to: :scheduled, guard: :approval_recorded?
    end

    event :start_publishing do
      transitions from: [ :scheduled, :failed ], to: :publishing, guard: :publishable?
    end

    event :mark_published do
      transitions from: :publishing, to: :published
    end

    event :mark_failed do
      transitions from: :publishing, to: :failed
    end

    event :cancel do
      transitions from: [ :approved, :scheduled, :failed ], to: :canceled
    end
  end

  def approve_by!(approver, scheduled_for: nil)
    raise ArgumentError, "approver é obrigatório" if approver.blank?
    raise AASM::InvalidTransition.new(self, :approve, :default) unless preview_ready?
    raise AASM::InvalidTransition.new(self, :approve, :default) unless credit_present?
    raise AASM::InvalidTransition.new(self, :approve, :default) unless authorization_active?

    transaction do
      update!(approved_at: Time.current, approved_by: approver,
              scheduled_for: scheduled_for || self.scheduled_for)
      approve!
    end
  end

  def approval_recorded?
    approved_at.present? && approved_by.present?
  end

  def preview_ready?
    preview_asset&.file&.attached?
  end

  def authorization_active?
    source_authorization&.active?
  end

  def credit_present?
    Clips::Credit.present?(description, channel_name: source_channel_name, video_url: original_video_url)
  end

  def source_channel_name
    source_authorization&.channel_name.presence || source_video&.channel_name
  end

  def original_video_url
    source_video&.original_url
  end

  def short? = format == "short"
  def regular? = format == "regular"

  def publishable?
    approval_recorded? && authorization_active? && credit_present? && preview_ready?
  end

  private

  def approvable?
    approval_recorded? && preview_ready? && credit_present? && authorization_active?
  end

  def credit_required?
    description.present? || pending_review? || approved? || scheduled? || publishing? || published?
  end

  def credit_must_remain
    return if credit_present?

    errors.add(:description, "precisa manter o nome do canal autorizado e o link do vídeo original")
  end

  def cut_within_format
    duration = duration_seconds.to_d
    if short? && duration > SHORT_MAX_SECONDS
      errors.add(:duration_seconds, "Short tem no máximo #{SHORT_MAX_SECONDS} segundos")
    elsif regular? && duration <= REGULAR_MIN_SECONDS
      errors.add(:duration_seconds, "corte regular precisa ter mais de #{REGULAR_MIN_SECONDS} segundos")
    elsif regular? && duration > REGULAR_MAX_SECONDS
      errors.add(:duration_seconds, "corte regular tem no máximo #{REGULAR_MAX_SECONDS} segundos")
    end
  end

  def cut_within_source
    return if start_seconds.blank? || end_seconds.blank?

    if end_seconds <= start_seconds
      errors.add(:end_seconds, "precisa ser depois do início")
    end

    source_duration = source_video&.duration_seconds
    return if source_duration.blank?

    if start_seconds.negative? || end_seconds > source_duration
      errors.add(:base, "o corte precisa caber no vídeo de origem")
    end
  end
end
