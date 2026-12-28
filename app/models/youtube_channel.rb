# Canal de cortes e credencial OAuth. Separado de Account, que é Meta.
# Pode ficar vazio enquanto o canal de cortes não existir.
class YoutubeChannel < ApplicationRecord
  belongs_to :project
  has_many :clips, dependent: :nullify

  encrypts :access_token
  encrypts :refresh_token

  def connected?
    channel_id.present? && refresh_token.present?
  end
end
