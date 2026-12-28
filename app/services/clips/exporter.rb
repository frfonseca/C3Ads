require "zip"

module Clips
  # Exportação manual enquanto o canal de cortes não existe ou a API falha.
  # O zip leva o arquivo cortado, título e descrição com o crédito.
  class Exporter
    def initialize(clip)
      @clip = clip
    end

    def call
      buffer = Zip::OutputStream.write_buffer(StringIO.new) do |zip|
        zip.put_next_entry("publicacao.txt")
        zip.write(publication_text)

        if @clip.preview_asset&.file&.attached?
          zip.put_next_entry("corte.mp4")
          zip.write(@clip.preview_asset.file.download)
        end
      end
      buffer.tap(&:rewind)
    end

    private

    def publication_text
      [
        "Título: #{@clip.title}",
        "",
        @clip.description.to_s,
        "",
        "Formato: #{@clip.format}",
        "Canal de origem: #{@clip.source_channel_name}",
        "Vídeo original: #{@clip.original_video_url}"
      ].join("\n")
    end
  end
end
