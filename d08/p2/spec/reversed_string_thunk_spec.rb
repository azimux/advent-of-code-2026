RSpec.describe ReversedStringThunk do
  context "when thunk proxies to a String" do
    let(:original_string) { "abcdefgh" }
    let(:thunk) { described_class.new(original_string) }

    describe "#length" do
      subject { thunk.length }

      it { is_expected.to be original_string.length }
    end

    describe "#to_s" do
      subject { thunk.to_s }

      it { is_expected.to be_a String }
      it { is_expected.to eq "hgfedcba" }
    end

    describe "#[]" do
      subject { thunk[1] }

      it { is_expected.to be_a String }
      it { is_expected.to eq "g" }

      context "with a range" do
        subject { thunk[1..2] }

        it { is_expected.to be_a SubstringThunk }
        it { is_expected.to eq "gf" }
      end
    end

    describe "#reverse" do
      subject { thunk.reverse }

      it { is_expected.to eq original_string }
    end
  end
end
