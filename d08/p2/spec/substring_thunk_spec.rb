RSpec.describe SubstringThunk do
  context "when thunk proxies to a String" do
    let(:thunk) { SubstringThunk.new("abcdefgh", 1, 3) }

    describe "#length" do
      subject { thunk.length }

      it { is_expected.to be 3 }
    end

    describe "#to_s" do
      subject { thunk.to_s }

      it { is_expected.to be_a String }
      it { is_expected.to eq "bcd" }
    end

    describe "#[]" do
      subject { thunk[1] }

      it { is_expected.to be_a String }
      it { is_expected.to eq "c" }

      context "with a range" do
        subject { thunk[1..2] }

        it { is_expected.to be_a String }
        it { is_expected.to eq "cd" }
      end
    end

    describe "#reverse" do
      subject { thunk.reverse }

      it { is_expected.to eq "dcb" }
      it { is_expected.to be_a ReversedStringThunk }
    end
  end
end
