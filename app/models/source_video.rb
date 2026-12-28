# Um vídeo de um canal autorizado, baixado pelo próprio pipeline.
# A pessoa cola a URL; o sistema resolve o canal e recusa o que não estiver autorizado.
class SourceVideo < ApplicationRecord
  include AASM

  PLATFORMS = %w[youtube].freeze

  belongs_to :project
  belongs_to :source_authorization
  belongs_to :asset, optional: true
  has_many :clips, dependent: :destroy

  attribute :transcript, ActiveRecord::Type::Json.new, default: -> { {} }

  validates :platform, inclusion: { in: PLATFORMS }
  validates :video_id, :video_url, :channel_id, :channel_name, presence: true

  aasm column: :state do
    state :pending_download, initial: true
    state :downloading, :received, :preparing, :ready, :failed

    event :start_download do
      transitions from: [ :pending_download, :failed ], to: :downloading
    end

    event :finish_download do
      transitions from: :downloading, to: :received
    end

    event :start_preparation do
      transitions from: [ :received, :failed ], to: :preparing
    end

    event :finish_preparation do
      transitions from: :preparing, to: :ready
    end

    event :mark_failed do
      transitions from: [ :pending_download, :downloading, :received, :preparing ], to: :failed
    end
  end

  def file_attached?
    asset&.file&.attached?
  end

  def original_url
    video_url.presence || "https://www.youtube.com/watch?v=#{video_id}"
  end
end
