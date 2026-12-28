module Clips
  # Um Short e um regular fixos, quando a duração da origem permite.
  class FakeSuggester
    def initialize(project = nil)
      @project = project
    end

    def suggest(source_video)
      duration = source_video.duration_seconds.to_f
      clips = []

      short_end = [ 45, duration, Clip::SHORT_MAX_SECONDS ].min
      if short_end.positive?
        clips << proposal("short", 0, short_end, source_video, "abertura do vídeo")
      end

      if duration > Clip::REGULAR_MIN_SECONDS
        regular_end = [ duration, Clip::REGULAR_MAX_SECONDS ].min
        regular_end = Clip::REGULAR_MIN_SECONDS + 1 if regular_end <= Clip::REGULAR_MIN_SECONDS
        regular_end = [ regular_end, duration ].min
        if regular_end > Clip::REGULAR_MIN_SECONDS
          clips << proposal("regular", 0, regular_end, source_video, "trecho contínuo acima de 60s")
        end
      end

      clips.first(Suggester::MAX_SUGGESTIONS)
    end

    private

    def proposal(format, start_seconds, end_seconds, source_video, reason)
      {
        "format" => format,
        "start" => start_seconds,
        "end" => end_seconds,
        "title" => "#{source_video.title.presence || 'Corte'} (#{format})",
        "description" => "Corte sugerido automaticamente.",
        "reason" => reason
      }
    end
  end
end
