module Transcription
  class FakeTranscriber
    def transcribe(source_video)
      duration = source_video.duration_seconds.to_f
      duration = 120 if duration <= 0
      segments = []
      t = 0.0
      while t < duration
        finish = [ t + 10, duration ].min
        segments << {
          "start" => t,
          "end" => finish,
          "text" => "Trecho #{segments.size + 1} de #{source_video.title.presence || source_video.video_id}."
        }
        t = finish
      end

      {
        "provider" => "fake",
        "language" => "pt-BR",
        "segments" => segments,
        "text" => segments.map { |s| s["text"] }.join(" ")
      }
    end
  end
end
