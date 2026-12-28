# Despacha cortes agendados cujo horário venceu. Só entra quem tem aprovação
# registrada e autorização ainda ativa.
class DispatchScheduledClipsJob < ApplicationJob
  queue_as :default

  def perform
    Clip.publishable.where(scheduled_for: ..Time.current).find_each do |clip|
      next unless clip.approval_recorded?
      next unless clip.authorization_active?

      PublishClipJob.perform_later(clip.id)
    end
  end
end
