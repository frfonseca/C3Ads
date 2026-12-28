# Baixa o vídeo autorizado. Fila video: arquivo grande e I/O longo não ocupam
# a publicação. Retry não baixa de novo se o arquivo já estiver anexado.
class DownloadSourceVideoJob < ApplicationJob
  queue_as :video

  def perform(source_video_id)
    video = SourceVideo.find(source_video_id)
    return if video.ready? || video.preparing?

    unless video.source_authorization.active?
      fail_video!(video, "autorização inativa para este canal")
      return
    end

    if video.file_attached?
      video.update!(state: "received", downloaded_at: video.downloaded_at || Time.current) unless video.received?
      PrepareSourceVideoJob.perform_later(video.id)
      return
    end

    return if video.received?

    video.start_download! if video.may_start_download?

    Dir.mktmpdir do |dir|
      path = File.join(dir, "source.mp4")
      Youtube::SourceClient.build.download(video.video_id, path)

      asset = video.project.assets.create!(
        kind: "video",
        visibility: "private",
        title: video.title.presence || "Origem #{video.video_id}",
        file: { io: File.open(path), filename: File.basename(path), content_type: "video/mp4" }
      )
      video.update!(asset:, downloaded_at: Time.current)
    end

    video.finish_download! if video.may_finish_download?
    PrepareSourceVideoJob.perform_later(video.id)
  rescue StandardError => e
    Rails.logger.error("[DownloadSourceVideoJob] video=#{source_video_id} #{e.class}: #{e.message}")
    fail_video!(video, e.message) if video
    raise
  end

  private

  def fail_video!(video, message)
    video.update!(failure_reason: message)
    video.mark_failed! if video.may_mark_failed?
    SystemAlert.raise_alert(
      kind: "source_download_failed",
      severity: "warning",
      message: "Falha ao baixar o vídeo #{video.video_id}: #{message}",
      context: { source_video_id: video.id, project_id: video.project_id }
    )
  end
end
