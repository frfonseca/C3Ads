# Renderiza a prévia cortada. Só então o Clip vai para pending_review.
# A pessoa precisa ver o corte, não o vídeo inteiro. Render não publica.
class RenderClipPreviewJob < ApplicationJob
  queue_as :video

  def perform(clip_id)
    clip = Clip.find(clip_id)
    return if clip.pending_review? || clip.preview_ready?
    return unless clip.generating? || clip.draft?

    clip.start_generation! if clip.may_start_generation?

    unless clip.source_authorization.active?
      fail_clip!(clip, "autorização inativa para este canal")
      return
    end

    attach_preview!(clip)
    clip.finish_generation! if clip.may_finish_generation?

    SystemAlert.raise_alert(
      kind: "clip_pending_review",
      severity: "info",
      message: "#{clip.project.name}: um corte aguarda sua aprovação.",
      context: { clip_id: clip.id, project_id: clip.project_id }
    )
  rescue StandardError => e
    Rails.logger.error("[RenderClipPreviewJob] clip=#{clip_id} #{e.class}: #{e.message}")
    fail_clip!(clip, e.message) if clip
    raise
  end

  private

  def attach_preview!(clip)
    Dir.mktmpdir do |dir|
      output = File.join(dir, "clip-#{clip.id}.mp4")
      render_file!(clip, output)

      asset = clip.project.assets.create!(
        kind: "video",
        visibility: "private",
        title: "Prévia do corte ##{clip.id}",
        file: { io: File.open(output), filename: File.basename(output), content_type: "video/mp4" }
      )
      clip.update!(preview_asset: asset)
    end
  end

  def render_file!(clip, output)
    if Video::ClipBuilder.available?
      Video::ClipBuilder.new(clip).render!(output)
    elsif Rails.env.test? || ENV["VIDEO_FAKE"] == "true"
      File.binwrite(output, clip.source_video.asset.file.download)
    else
      raise Video::ClipBuilder::FfmpegMissing, "ffmpeg indisponível neste ambiente"
    end
  end

  def fail_clip!(clip, message)
    clip.update!(failure_reason: message)
    clip.fail_generation! if clip.may_fail_generation?
    SystemAlert.raise_alert(
      kind: "clip_preview_failed",
      severity: "warning",
      message: "Falha ao renderizar a prévia do corte ##{clip.id}: #{message}",
      context: { clip_id: clip.id, project_id: clip.project_id }
    )
  end
end
