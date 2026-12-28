# Propõe cortes a partir da transcrição. Cada proposta vira um Clip em
# generating, com crédito. Nunca aprova nem publica.
class SuggestClipsJob < ApplicationJob
  queue_as :video

  def perform(source_video_id)
    video = SourceVideo.find(source_video_id)
    return unless video.ready?
    return if video.clips.exists?

    unless video.source_authorization.active?
      fail_video!(video, "autorização inativa para este canal")
      return
    end

    return if cost_limit_reached?(video)

    proposals = Clips::Suggester.build(video.project).suggest(video)
    created = proposals.filter_map { |proposal| build_clip(video, proposal) }
    created.each { |clip| RenderClipPreviewJob.perform_later(clip.id) }

    if created.empty?
      SystemAlert.raise_alert(
        kind: "clip_suggestion_empty",
        severity: "info",
        message: "Nenhum corte válido foi sugerido para #{video.title.presence || video.video_id}.",
        context: { source_video_id: video.id, project_id: video.project_id }
      )
    end
  rescue StandardError => e
    Rails.logger.error("[SuggestClipsJob] video=#{source_video_id} #{e.class}: #{e.message}")
    raise
  end

  private

  def cost_limit_reached?(video)
    return false unless GenerationCost.limit_reached?(video.project)

    SystemAlert.raise_alert(
      kind: "cost_limit_reached",
      severity: "warning",
      message: "Limite mensal de custo do projeto #{video.project.name} atingido. " \
               "Sugestão de cortes bloqueada até o próximo mês ou até você aumentar o limite.",
      context: { project_id: video.project_id, source_video_id: video.id }
    )
    true
  end

  def build_clip(video, proposal)
    format = proposal["format"].to_s
    start_seconds = proposal["start"].to_d
    end_seconds = proposal["end"].to_d
    duration = end_seconds - start_seconds
    return unless Clip::FORMATS.include?(format)
    return if duration <= 0
    return if video.duration_seconds.present? && (start_seconds.negative? || end_seconds > video.duration_seconds)

    description = Clips::Credit.ensure(
      proposal["description"],
      channel_name: video.source_authorization.channel_name,
      video_url: video.original_url
    )

    clip = video.clips.create!(
      project: video.project,
      source_authorization: video.source_authorization,
      youtube_channel: video.project.youtube_channel,
      format:,
      start_seconds:,
      end_seconds:,
      duration_seconds: duration,
      title: proposal["title"].presence || "Corte #{format}",
      description:,
      suggestion_reason: proposal["reason"],
      generation_meta: proposal,
      state: "generating"
    )
    clip
  rescue ActiveRecord::RecordInvalid => e
    Rails.logger.info("[SuggestClipsJob] proposta descartada: #{e.message}")
    nil
  end

  def fail_video!(video, message)
    video.update!(failure_reason: message)
    SystemAlert.raise_alert(
      kind: "clip_suggestion_blocked",
      severity: "warning",
      message: "Sugestão bloqueada para #{video.video_id}: #{message}",
      context: { source_video_id: video.id, project_id: video.project_id }
    )
  end
end
