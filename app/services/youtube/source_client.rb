module Youtube
  # Resolve o canal dono do vídeo e baixa o arquivo. Toda chamada externa
  # passa por aqui. Sem credencial, o fake permite exercitar a esteira.
  class SourceClient
    class Error < StandardError; end

    def self.build
      if fake?
        FakeSourceClient.new
      else
        new
      end
    end

    def self.fake?
      ENV["YOUTUBE_FAKE"] == "true" || Rails.env.test? || !real_available?
    end

    def self.real_available?
      yt_dlp_available? || ENV["YOUTUBE_API_KEY"].present?
    end

    def self.yt_dlp_available?
      system("which yt-dlp > /dev/null 2>&1")
    end

    def metadata(video_id)
      url = "https://www.youtube.com/watch?v=#{video_id}"
      if self.class.yt_dlp_available?
        metadata_from_yt_dlp(url)
      elsif ENV["YOUTUBE_API_KEY"].present?
        metadata_from_api(video_id)
      else
        raise Error, "não há como resolver o canal do vídeo"
      end
    end

    def download(video_id, destination)
      raise Error, "yt-dlp não está instalado" unless self.class.yt_dlp_available?

      url = "https://www.youtube.com/watch?v=#{video_id}"
      success = system(
        "yt-dlp", "--no-playlist", "-f", "bv*+ba/b", "--merge-output-format", "mp4",
        "-o", destination, "--", url,
        out: File::NULL, err: File::NULL
      )
      raise Error, "falha ao baixar o vídeo" unless success && File.exist?(destination)

      destination
    end

    private

    def metadata_from_yt_dlp(url)
      output = IO.popen([ "yt-dlp", "--dump-json", "--no-playlist", "--", url ], err: File::NULL, &:read)
      raise Error, "não foi possível ler os metadados do vídeo" if output.blank?

      data = JSON.parse(output)
      {
        "video_id" => data["id"],
        "title" => data["title"],
        "channel_id" => data["channel_id"],
        "channel_name" => data["channel"].presence || data["uploader"],
        "duration_seconds" => data["duration"].to_f,
        "width" => data["width"],
        "height" => data["height"],
        "canonical_url" => data["webpage_url"].presence || url
      }
    rescue JSON::ParserError
      raise Error, "metadados do YouTube inválidos"
    end

    def metadata_from_api(video_id)
      response = Faraday.get(
        "https://www.googleapis.com/youtube/v3/videos",
        { part: "snippet,contentDetails", id: video_id, key: ENV["YOUTUBE_API_KEY"] }
      )
      raise Error, "YouTube API #{response.status}" unless response.success?

      item = JSON.parse(response.body).dig("items", 0)
      raise Error, "vídeo não encontrado ou indisponível" if item.blank?

      snippet = item["snippet"] || {}
      {
        "video_id" => video_id,
        "title" => snippet["title"],
        "channel_id" => snippet["channelId"],
        "channel_name" => snippet["channelTitle"],
        "duration_seconds" => iso8601_duration(item.dig("contentDetails", "duration")),
        "width" => nil,
        "height" => nil,
        "canonical_url" => "https://www.youtube.com/watch?v=#{video_id}"
      }
    end

    def iso8601_duration(value)
      match = value.to_s.match(/\APT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?\z/)
      return 0 unless match

      match[1].to_i * 3600 + match[2].to_i * 60 + match[3].to_i
    end
  end
end
