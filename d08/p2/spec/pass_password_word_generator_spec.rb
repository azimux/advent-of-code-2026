RSpec.describe PassPasswordWordGenerator do
  let(:generator) do
    described_class.new(seed, password_start, password_length)
  end
  let(:seed) { "abcde" }
  let(:password_start) { 60 }
  let(:password_length) { 8 }

  it "generates the correct word", :focus do
    expect(generator.word).to eq("dceacbed")
  end
end
