module Transcription
  # Transcrição com timestamps. Sem Whisper no ambiente, o fake mantém a
  # esteira andando; o custo de LLM, quando houver, entra no teto do projeto.
  class Transcriber
    def self.build
      if ENV["TRANSCRIBE_FAKE"] == "true" || Rails.env.test? || !whisper_available?
        FakeTranscriber.new
      else
        new
      end
    end

    def self.whisper_available?
      system("which whisper > /dev/null 2>&1")
    end

    def transcribe(source_video)
      raise "arquivo de origem ausente" unless source_video.file_attached?

      Dir.mktmpdir do |dir|
        input = File.join(dir, "source.mp4")
        File.binwrite(input, source_video.asset.file.download)
        output_base = File.join(dir, "transcript")
        success = system("whisper", input, "--model", "small", "--language", "Portuguese",
                         "--output_format", "json", "--output_dir", dir,
                         out: File::NULL, err: File::NULL)
        raise "whisper falhou" unless success

        json_path = Dir[File.join(dir, "*.json")].first
        raise "whisper não gerou JSON" if json_path.blank?

        data = JSON.parse(File.read(json_path))
        segments = Array(data["segments"]).map do |segment|
          { "start" => segment["start"].to_f, "end" => segment["end"].to_f, "text" => segment["text"].to_s.strip }
        end
        { "provider" => "whisper", "language" => data["language"], "segments" => segments,
          "text" => data["text"].to_s }
      end
    end
  end
end
