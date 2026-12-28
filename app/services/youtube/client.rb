module Youtube
  # Upload no canal de cortes. `.build` devolve o fake quando o canal ainda
  # não existe ou não há credencial — a esteira segue até aprovação e exportação.
  class Client
    API = "https://www.googleapis.com/upload/youtube/v3".freeze

    class Error < StandardError; end

    def self.build(channel = nil)
      if ENV["YOUTUBE_FAKE"] == "true" || channel.nil? || !channel.connected?
        FakeClient.new(channel)
      else
        new(channel)
      end
    end

    def initialize(channel)
      @channel = channel
    end

    # Upload resumível. O job grava o id assim que o YouTube devolve, para o
    # retry não duplicar.
    def upload(file_path:, title:, description:, privacy_status: "public")
      token = refresh_access_token!
      init = Faraday.post("#{API}/videos?uploadType=resumable&part=snippet,status") do |req|
        req.headers["Authorization"] = "Bearer #{token}"
        req.headers["Content-Type"] = "application/json; charset=UTF-8"
        req.headers["X-Upload-Content-Type"] = "video/mp4"
        req.body = {
          snippet: { title:, description: },
          status: { privacyStatus: privacy_status, selfDeclaredMadeForKids: false }
        }.to_json
      end
      raise Error, "YouTube upload init #{init.status}" unless init.success?

      upload_url = init.headers["location"]
      raise Error, "YouTube não devolveu URL de upload" if upload_url.blank?

      body = File.binread(file_path)
      put = Faraday.put(upload_url) do |req|
        req.headers["Authorization"] = "Bearer #{token}"
        req.headers["Content-Type"] = "video/mp4"
        req.body = body
      end
      raise Error, "YouTube upload #{put.status}" unless put.success?

      data = JSON.parse(put.body)
      { "id" => data["id"], "upload_id" => upload_url }
    end

    private

    def refresh_access_token!
      return @channel.access_token if @channel.access_token.present? &&
                                      @channel.token_expires_at.present? &&
                                      @channel.token_expires_at > 1.minute.from_now

      response = Faraday.post("https://oauth2.googleapis.com/token", {
        client_id: ENV.fetch("YOUTUBE_CLIENT_ID"),
        client_secret: ENV.fetch("YOUTUBE_CLIENT_SECRET"),
        refresh_token: @channel.refresh_token,
        grant_type: "refresh_token"
      })
      raise Error, "falha ao renovar token do YouTube" unless response.success?

      data = JSON.parse(response.body)
      @channel.update!(
        access_token: data["access_token"],
        token_expires_at: data["expires_in"].to_i.seconds.from_now
      )
      data["access_token"]
    end
  end
end
