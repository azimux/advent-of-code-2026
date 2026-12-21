class StringThunk
  # class << self
  #   def new(...)
  #     thunk = super
  #
  #     if thunk.size < 1000
  #       thunk.to_s
  #     else
  #       thunk
  #     end
  #   end
  #
  #   def create(...)
  #     Class.instance_method(:new).bind_call(self, ...)
  #   end
  # end

  def ==(other)
    if other.is_a?(String)
      to_s == other
    else
      # This would need to be handled by subclasses and makes sense to cover
      # but we only care about equality in the test suite so going to be lazy
      # about it unless it becomes an issue
      # simplecov:disable
      super
      # simplecov:enable
    end
  end

  def reverse = ReversedStringThunk.new(self)
  def size = length
end

class CombinedStringThunk < StringThunk
  attr_accessor :strings

  def initialize(strings) = self.strings = strings
  def length = @length ||= strings.sum(&:length)

  EMPTY_STRING = "".freeze

  def [](arg)
    case arg
    when Range
      i, j = arg.minmax

      return EMPTY_STRING if i.nil? && j.nil?

      i_substring_index, i_offset = string_index_and_offset_for(i)
      j_substring_index, j_offset = string_index_and_offset_for(j)

      relevant_strings = strings[i_substring_index..j_substring_index]

      # simplecov:disable
      case relevant_strings
      # simplecov:enable
      in first_string, *mid_strings, last_string
        first_string = SubstringThunk.new(first_string, i - i_offset, first_string.length - 1)
        last_string = SubstringThunk.new(last_string, 0, j - j_offset)

        CombinedStringThunk.new([first_string, *mid_strings, last_string])
      in [first_string]
        SubstringThunk.new(first_string, i - i_offset, j - j_offset)
      end
    when Integer
      string_index, offset = string_index_and_offset_for(arg)

      strings[string_index][arg - offset]
    else
      # simplecov:disable
      raise ArgumentError, "not sure what to do with #{arg}"
      # simplecov:enable
    end
  end

  def to_s = @to_s ||= strings.join.freeze

  def <<(other)
    @length += other.length if defined?(@length)

    strings << other
  end

  private

  def string_index_and_offset_for(i)
    elements_past = 0

    strings.each.with_index do |string, string_index|
      offset = elements_past
      elements_past += string.length

      return [string_index, offset] if elements_past > i
    end

    # simplecov:disable
    raise "Couldn't find string index for element i"
    # simplecov:enable
  end
end

class ReversedStringThunk < StringThunk
  attr_accessor :string

  def initialize(string) = self.string = string
  def reverse = string
  def to_s = @to_s ||= string.to_s.reverse.freeze
  def length = @length ||= string.length

  def [](arg)
    case arg
    when Range
      i, j = arg.minmax

      SubstringThunk.new(self, i, j)
    when Integer
      string[size - 1 - arg]
    else
      # simplecov:disable
      raise ArgumentError, "not sure what to do with #{arg}"
      # simplecov:enable
    end
  end
end

class SubstringThunk < StringThunk
  attr_accessor :string, :i, :j

  def initialize(string, i, j)
    self.string = string
    self.i = i
    self.j = j
  end

  def to_s = @to_s ||= (i..j).map { string[it] }.join.freeze
  def length = @length ||= j - i + 1

  def [](arg)
    case arg
    when Range
      sub_i = arg.min + i
      sub_j = arg.max + i

      # simplecov:disable
      raise "out of bounds!" if sub_j > j
      # simplecov:enable

      string[Range.new(sub_i, sub_j, arg.exclude_end?)]
    when Integer
      string[arg + i]
    else
      # simplecov:disable
      raise ArgumentError, "not sure what to do with #{arg}"
      # simplecov:enable
    end
  end
end

class PassPasswordWordGenerator
  class GeneratorStringThunk < StringThunk
    attr_accessor :generator_step_count

    def initialize(generator_step_count)
      self.generator_step_count = generator_step_count
    end

    def length = generator_step_count

    def [](arg)
      raise "wtf"
    end
  end

  attr_accessor :seed,
                :password_start,
                :password_end,
                :generated_string,
                :generator_step_count

  def initialize(seed, password_start, password_length)
    self.password_start = password_start - 1
    self.password_end = password_start + password_length - 1
    # self.generated_string = CombinedStringThunk.create([seed])
    self.generated_string = CombinedStringThunk.new([seed])
    self.generator_step_count = 0
  end

  def word
    extend! until generated_string.length >= password_end

    generated_string[password_start...password_end]
  end

  def extend!
    extension_start_index = generator_step_count
    extension_stop_index = extension_start_index + generator_step_count + 1

    extension = generated_string[extension_start_index...extension_stop_index]

    self.generator_step_count += 1

    generated_string << extension.reverse

    if generator_step_count % 10_000 == 0
      puts "#{Time.now} adding extension #{generator_step_count}"
      puts "#{Time.now} with size #{generated_string.size}"
    end
  end
end
