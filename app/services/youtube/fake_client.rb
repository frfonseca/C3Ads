module Youtube
  # Registra uploads em memória. Usado enquanto o canal de cortes não existe
  # ou não há OAuth.
  class FakeClient
    attr_reader :calls

    def initialize(channel = nil)
      @channel = channel
      @calls = []
    end

    def upload(file_path:, title:, description:, privacy_status: "public")
      record(:upload, file_path:, title:, description:, privacy_status:)
      { "id" => "fake_yt_#{next_id}", "upload_id" => "fake_upload_#{@id}" }
    end

    private

    def next_id = (@id = @id.to_i + 1)

    def record(method, **args)
      @calls << { method:, args:, at: Time.current }
    end
  end
end
