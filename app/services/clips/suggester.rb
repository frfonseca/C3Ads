module Clips
  # Lê a transcrição e propõe cortes. Nunca aprova nem publica.
  # Padrão conservador: no máximo um Short e um regular por vídeo.
  class Suggester
    MAX_SUGGESTIONS = 2

    def self.build(project = nil)
      if ENV["LLM_FAKE"] == "true" || !Content::Generator.credentials_present?
        FakeSuggester.new(project)
      else
        new(project)
      end
    end

    def initialize(project)
      @project = project
    end

    def suggest(source_video)
      chat = RubyLLM.chat(model: @project&.llm_model, provider: @project&.llm_provider&.to_sym)
      prompt = <<~PROMPT
        Proponha no máximo #{MAX_SUGGESTIONS} cortes deste vídeo.
        Short: até #{Clip::SHORT_MAX_SECONDS}s, vertical.
        Regular: mais de #{Clip::REGULAR_MIN_SECONDS}s e até #{Clip::REGULAR_MAX_SECONDS}s.
        Devolva JSON: {"clips":[{"format":"short|regular","start":0,"end":45,"title":"...","description":"...","reason":"..."}]}
        Transcrição:
        #{source_video.transcript["text"]}
        Segmentos: #{source_video.transcript["segments"].to_json}
        Duração: #{source_video.duration_seconds}
      PROMPT

      result = chat.ask(prompt).content
      parsed = result.is_a?(Hash) ? result : JSON.parse(result.to_s)
      Array(parsed["clips"]).first(MAX_SUGGESTIONS)
    rescue StandardError
      FakeSuggester.new(@project).suggest(source_video)
    end
  end
end
