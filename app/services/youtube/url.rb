module Youtube
  # Aceita só URL ou id de vídeo do YouTube. Vimeo e canal arbitrário são recusados.
  class Url
    VIDEO_ID = /\A[\w-]{11}\z/
    HOSTS = %w[youtube.com www.youtube.com m.youtube.com youtu.be www.youtu.be].freeze

    class Invalid < StandardError; end
    class UnsupportedPlatform < StandardError; end

    attr_reader :video_id, :canonical_url

    def self.parse(input)
      new(input).tap(&:parse!)
    end

    def initialize(input)
      @raw = input.to_s.strip
    end

    def parse!
      raise Invalid, "informe a URL ou o id de um vídeo do YouTube" if @raw.blank?
      raise UnsupportedPlatform, "Vimeo entra depois; nesta entrega só YouTube" if vimeo?

      @video_id = extract_id
      raise Invalid, "URL de vídeo do YouTube inválida" unless @video_id&.match?(VIDEO_ID)

      @canonical_url = "https://www.youtube.com/watch?v=#{@video_id}"
      self
    end

    private

    def vimeo?
      @raw.match?(%r{vimeo\.com}i)
    end

    def extract_id
      return @raw if @raw.match?(VIDEO_ID)

      uri = URI.parse(@raw)
      return unless uri.is_a?(URI::HTTP)
      return unless HOSTS.include?(uri.host)

      if uri.host.include?("youtu.be")
        uri.path.delete_prefix("/").split("/").first
      elsif uri.path.start_with?("/shorts/", "/embed/", "/live/")
        uri.path.split("/")[2]
      else
        Rack::Utils.parse_query(uri.query)["v"]
      end
    rescue URI::InvalidURIError
      nil
    end
  end
end
