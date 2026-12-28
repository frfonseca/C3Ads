module Youtube
  # Metadados e arquivo determinísticos. Não fala com o YouTube.
  # O canal devolvido precisa ter sido registrado pelo operador — o fake não
  # inventa autorização.
  class FakeSourceClient
    attr_reader :calls

    class << self
      attr_accessor :catalog
    end
    self.catalog = {}

    def initialize
      @calls = []
    end

    def metadata(video_id)
      record(:metadata, video_id)
      entry = self.class.catalog[video_id] || default_entry(video_id)
      raise SourceClient::Error, "vídeo fake sem canal configurado" if entry["channel_id"].blank?

      entry.merge("video_id" => video_id)
    end

    def download(video_id, destination)
      record(:download, video_id, destination)
      source = Rails.root.join("spec/fixtures/files/source.mp4")
      raise SourceClient::Error, "fixture de vídeo ausente" unless source.exist?

      FileUtils.cp(source, destination)
      destination
    end

    private

    def default_entry(video_id)
      {
        "title" => "Vídeo fake #{video_id}",
        "channel_id" => ENV["YOUTUBE_FAKE_CHANNEL_ID"].to_s,
        "channel_name" => ENV["YOUTUBE_FAKE_CHANNEL_NAME"].presence || "Canal autorizado",
        "duration_seconds" => 120,
        "width" => 1920,
        "height" => 1080,
        "canonical_url" => "https://www.youtube.com/watch?v=#{video_id}"
      }
    end

    def record(method, *args)
      @calls << { method:, args:, at: Time.current }
    end
  end
end
