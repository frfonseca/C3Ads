require "rails_helper"

RSpec.describe Clip do
  describe "aprovação obrigatória" do
    it "não permite aprovar sem registrar quem aprovou" do
      clip = create(:clip, :pending_review)

      expect { clip.approve! }.to raise_error(AASM::InvalidTransition)
      expect(clip.reload).not_to be_approved
    end

    it "aprova quando quem aprovou está registrado" do
      clip = create(:clip, :pending_review)

      clip.approve_by!("frederico")

      expect(clip).to be_approved
      expect(clip.approved_by).to eq("frederico")
      expect(clip.approved_at).to be_present
    end

    it "recusa aprovador em branco" do
      clip = create(:clip, :pending_review)

      expect { clip.approve_by!("") }.to raise_error(ArgumentError)
      expect(clip.reload).to be_pending_review
    end

    it "não agenda um corte aprovado se a aprovação for apagada" do
      clip = create(:clip, :approved)
      clip.update_columns(approved_at: nil, approved_by: nil)

      expect { clip.schedule! }.to raise_error(AASM::InvalidTransition)
    end

    it "não inicia publicação sem aprovação registrada" do
      clip = create(:clip, :scheduled)
      clip.update_columns(approved_at: nil, approved_by: nil)

      expect { clip.start_publishing! }.to raise_error(AASM::InvalidTransition)
    end

    it "não tem nenhum caminho de draft a published sem passar por aprovação" do
      clip = create(:clip, state: "draft")

      expect(clip).to be_draft
      expect { clip.start_publishing! }.to raise_error(AASM::InvalidTransition)
      expect { clip.mark_published! }.to raise_error(AASM::InvalidTransition)
      expect { clip.schedule! }.to raise_error(AASM::InvalidTransition)
      expect(clip.reload).to be_draft
    end

    it "percorre o caminho feliz completo" do
      clip = create(:clip, :pending_review)

      clip.approve_by!("frederico", scheduled_for: 2.hours.from_now)
      clip.schedule!
      clip.start_publishing!
      clip.mark_published!

      expect(clip).to be_published
    end

    it "recusa aprovar sem prévia pronta" do
      clip = create(:clip, state: "pending_review")

      expect { clip.approve_by!("frederico") }.to raise_error(AASM::InvalidTransition)
      expect(clip.reload).to be_pending_review
    end
  end

  describe "crédito" do
    it "não aprova descrição sem o nome do canal" do
      clip = create(:clip, :pending_review)
      clip.update_columns(description: "Vídeo original: #{clip.original_video_url}")

      expect { clip.approve_by!("frederico") }.to raise_error(AASM::InvalidTransition)
    end

    it "não aprova descrição sem o link do original" do
      clip = create(:clip, :pending_review)
      clip.update_columns(description: "Crédito: #{clip.source_channel_name}")

      expect { clip.approve_by!("frederico") }.to raise_error(AASM::InvalidTransition)
    end

    it "recusa salvar descrição sem o nome ou o link" do
      clip = create(:clip, :pending_review)

      expect(clip.update(description: "Texto sem crédito")).to be(false)
      expect(clip.errors[:description].join).to match(/canal autorizado/)
    end

    it "aceita reescrever a redação se o nome e o link permanecerem" do
      clip = create(:clip, :pending_review)
      texto = "Trecho comentado. Canal: #{clip.source_channel_name}. Original: #{clip.original_video_url}"

      expect(clip.update(description: texto)).to be(true)
    end
  end

  describe "autorização" do
    it "não aprova se a autorização foi revogada" do
      clip = create(:clip, :pending_review)
      clip.source_authorization.revoke!

      expect { clip.approve_by!("frederico") }.to raise_error(AASM::InvalidTransition)
    end

    it "não publica se a autorização foi revogada" do
      clip = create(:clip, :scheduled)
      clip.source_authorization.revoke!

      expect { clip.start_publishing! }.to raise_error(AASM::InvalidTransition)
    end
  end

  describe "formato" do
    it "recusa Short acima de 60 segundos" do
      clip = build(:clip, format: "short", start_seconds: 0, end_seconds: 61, duration_seconds: 61)

      expect(clip).not_to be_valid
    end

    it "recusa regular com 60 segundos ou menos" do
      clip = build(:clip, :regular, start_seconds: 0, end_seconds: 60, duration_seconds: 60)

      expect(clip).not_to be_valid
    end
  end
end
