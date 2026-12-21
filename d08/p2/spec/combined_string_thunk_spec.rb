RSpec.describe CombinedStringThunk do
  def expected_string = "abcdefgh"

  context "when thunk proxies to multiple String instances" do
    let(:original_strings) { ["abc", "de", "f", "gh"] }
    let(:thunk) { described_class.new(original_strings) }

    describe "#length" do
      subject { thunk.length }

      it { is_expected.to be original_strings.sum(&:length) }
    end

    describe "#to_s" do
      subject { thunk.to_s }

      it { is_expected.to be_a String }
      it { is_expected.to eq expected_string }
    end

    describe "#[]" do
      it "can find each character successfully" do
        expected_string.chars.each.with_index do |char, index|
          expect(thunk[index]).to eq char
        end
      end

      context "with a range" do
        it "can find substrings for every possible range" do
          [true, false].each do |exclude_end|
            0.upto(expected_string.size - 1) do |i|
              i.upto(expected_string.size - 1) do |j|
                range = Range.new(i, j, exclude_end)
                begin
                  expect(thunk[range]).to eq(expected_string[range])
                rescue Exception => e
                  binding.irb
                  raise
                end
              end
            end
          end
        end
      end
    end
  end
end
