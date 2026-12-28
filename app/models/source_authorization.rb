# Registro de que um canal autorizou cortes e publicação.
# Sem autorização ativa daquele canal, nada é baixado nem publicado.
# O crédito na descrição não substitui este registro.
class SourceAuthorization < ApplicationRecord
  PLATFORMS = %w[youtube].freeze
  SCOPES = %w[cuts_and_publish].freeze

  belongs_to :project
  has_many :source_videos, dependent: :restrict_with_error
  has_many :clips, dependent: :restrict_with_error
  has_one_attached :evidence

  validates :platform, inclusion: { in: PLATFORMS }
  validates :scope, inclusion: { in: SCOPES }
  validates :channel_id, :channel_url, :channel_name, :authorized_by, :authorized_at, presence: true

  scope :active, lambda {
    where(revoked_at: nil).where("expires_at IS NULL OR expires_at > ?", Time.current)
  }

  def active?
    revoked_at.nil? && (expires_at.nil? || expires_at > Time.current)
  end

  def revoke!
    update!(revoked_at: Time.current)
  end

  def self.active_for(project:, platform:, channel_id:)
    active.find_by(project:, platform:, channel_id:)
  end
end
