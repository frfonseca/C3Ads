require "rails_helper"

RSpec.describe Youtube::Url do
  it "extrai o id de watch, youtu.be e shorts" do
    expect(described_class.parse("https://www.youtube.com/watch?v=abcdefghijk").video_id).to eq("abcdefghijk")
    expect(described_class.parse("https://youtu.be/abcdefghijk").video_id).to eq("abcdefghijk")
    expect(described_class.parse("https://www.youtube.com/shorts/abcdefghijk").video_id).to eq("abcdefghijk")
    expect(described_class.parse("abcdefghijk").video_id).to eq("abcdefghijk")
  end

  it "recusa Vimeo" do
    expect { described_class.parse("https://vimeo.com/123") }.to raise_error(described_class::UnsupportedPlatform)
  end
end
