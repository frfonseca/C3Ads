class ClipsController < AdminController
  before_action :set_project
  before_action :set_clip, only: %i[show update approve reject export]

  def index
    @clips = @project.clips.order(created_at: :desc)
    @clips = @clips.where(state: params[:state]) if params[:state].present?
  end

  def show; end

  def update
    if @clip.update(clip_params)
      redirect_to [ @project, @clip ], notice: "Corte atualizado."
    else
      render :show, status: :unprocessable_entity
    end
  end

  def approve
    unless @clip.preview_ready?
      redirect_to [ @project, @clip ], alert: "A prévia ainda não está pronta."
      return
    end

    @clip.approve_by!(current_approver, scheduled_for: scheduled_for_param)
    @clip.schedule! if @clip.scheduled_for.present? && @clip.may_schedule?

    redirect_to [ @project, @clip ], notice: "Aprovado."
  rescue AASM::InvalidTransition, ArgumentError, ActiveRecord::RecordInvalid => e
    redirect_to [ @project, @clip ], alert: "Não foi possível aprovar: #{e.message}"
  end

  def reject
    @clip.reject!
    redirect_to project_clips_path(@project), notice: "Corte rejeitado."
  end

  def export
    zip = Clips::Exporter.new(@clip).call
    send_data zip.string, filename: "clip-#{@clip.id}.zip", type: "application/zip"
  end

  private

  def set_project = @project = Project.find(params[:project_id])
  def set_clip    = @clip = @project.clips.find(params[:id])

  def current_approver = session[:admin_name].presence || "admin"

  def scheduled_for_param
    return if params[:scheduled_for].blank?

    Time.zone.parse(params[:scheduled_for])
  end

  # Título e descrição podem ser corrigidos. Início, fim e formato ficam
  # como a sugestão definiu. O crédito não pode ser removido.
  def clip_params
    params.expect(clip: [ :title, :description ])
  end
end
