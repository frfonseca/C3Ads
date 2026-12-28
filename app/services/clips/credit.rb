module Clips
  # Crédito obrigatório na descrição: nome do canal autorizado e link do original.
  # A pessoa pode mudar a redação; não pode apagar o nome nem o link.
  module Credit
    module_function

    def block(channel_name:, video_url:)
      "Crédito: #{channel_name}\nVídeo original: #{video_url}"
    end

    def ensure(description, channel_name:, video_url:)
      text = description.to_s.strip
      return block(channel_name:, video_url:) if text.blank?
      return text if present?(text, channel_name:, video_url:)

      [ text, "", block(channel_name:, video_url:) ].join("\n")
    end

    def present?(description, channel_name:, video_url:)
      text = description.to_s
      name = channel_name.to_s
      url = video_url.to_s
      name.present? && url.present? && text.include?(name) && text.include?(url)
    end
  end
end
