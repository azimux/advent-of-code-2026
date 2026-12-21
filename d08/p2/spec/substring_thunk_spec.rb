RSpec.describe SubstringThunk do
  let(:thunk) { described_class.new("abcdefgh", 1, 3) }

  describe "#to_s" do
    subject { thunk.to_s }

    it { is_expected.to be_a String }
    it { is_expected.to eq "bcd" }
  end
end
