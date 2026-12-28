class SourceAuthorizationsController < AdminController
  before_action :set_project
  before_action :set_authorization, only: %i[show revoke]

  def index
    @authorizations = @project.source_authorizations.order(created_at: :desc)
  end

  def show; end

  def new
    @authorization = @project.source_authorizations.new(platform: "youtube", authorized_at: Time.current)
  end

  def create
    @authorization = @project.source_authorizations.new(authorization_params)
    @authorization.authorized_at ||= Time.current
    @authorization.platform = "youtube"
    if @authorization.save
      redirect_to [ @project, @authorization ], notice: "Autorização registrada."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def revoke
    @authorization.revoke!
    redirect_to project_source_authorizations_path(@project), notice: "Autorização revogada."
  end

  private

  def set_project = @project = Project.find(params[:project_id])
  def set_authorization = @authorization = @project.source_authorizations.find(params[:id])

  def authorization_params
    params.expect(source_authorization: [ :channel_id, :channel_url, :channel_name, :authorized_by,
                                         :authorized_at, :expires_at, :evidence_note, :evidence ])
  end
end
