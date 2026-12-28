require "rails_helper"

RSpec.describe SourceAuthorization do
  it "fica ativa sem prazo e sem revogação" do
    authorization = create(:source_authorization)
    expect(authorization).to be_active
  end

  it "deixa de valer depois de revogada" do
    authorization = create(:source_authorization, :revoked)
    expect(authorization).not_to be_active
  end

  it "deixa de valer depois do prazo" do
    authorization = create(:source_authorization, :expired)
    expect(authorization).not_to be_active
  end

  it "recusa plataforma Vimeo nesta entrega" do
    authorization = build(:source_authorization, platform: "vimeo")
    expect(authorization).not_to be_valid
  end
end
