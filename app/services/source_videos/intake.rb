module SourceVideos
  # Pedido de vídeo: resolve o canal, confere autorização ativa e só então grava.
  # Canal diferente, plataforma sem registro ou autorização vencida: recusa e
  # nada é gravado.
  class Intake
    class Refused < StandardError; end

    def initialize(project, source_client: Youtube::SourceClient.build)
      @project = project
      @source_client = source_client
    end

    def call(url_or_id)
      parsed = Youtube::Url.parse(url_or_id)
      metadata = @source_client.metadata(parsed.video_id)
      authorization = SourceAuthorization.active_for(
        project: @project, platform: "youtube", channel_id: metadata["channel_id"]
      )

      if authorization.nil?
        raise Refused, "download recusado: não há autorização ativa para o canal deste vídeo"
      end

      video = @project.source_videos.create!(
        source_authorization: authorization,
        platform: "youtube",
        video_id: parsed.video_id,
        video_url: metadata["canonical_url"].presence || parsed.canonical_url,
        title: metadata["title"],
        channel_id: metadata["channel_id"],
        channel_name: metadata["channel_name"].presence || authorization.channel_name,
        duration_seconds: metadata["duration_seconds"],
        width: metadata["width"],
        height: metadata["height"],
        state: "pending_download"
      )
      DownloadSourceVideoJob.perform_later(video.id)
      video
    rescue Youtube::Url::Invalid, Youtube::Url::UnsupportedPlatform => e
      raise Refused, e.message
    end
  end
end
