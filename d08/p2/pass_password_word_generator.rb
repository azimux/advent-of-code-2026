class StringThunk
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
end

class CombinedStringThunk < StringThunk
  attr_accessor :first, :second

  def initialize(first, second)
    self.first = first
    self.second = second
  end

  def [](arg)
    case arg
    when Range
      min, max = arg.minmax

      if max >= first.length
        first[arg]
      elsif min >= first.length
        second[min - first.length, max - first.length]
      else
        CombinedStringThunk.new(first[min..], second[...max])
      end
    when Integer
      if arg > first.size
        second[arg - first.size]
      else
        first[arg]
      end
    else
      raise ArgumentError, "not sure what to do with #{arg}"
    end
  end
end

class ReversedStringThunk < StringThunk
  attr_accessor :string

  def initialize(string) = self.string = string
  def reverse = string
  def to_s = string.to_s.reverse
  def length = string.length
  alias size length

  def [](arg)
    case arg
    when Range
      i, j = arg.minmax

      SubstringThunk.new(self, i, j)
    when Integer
      string[-arg - 1]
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

  def to_s = string.to_s[i..j]
  def reverse = ReversedStringThunk.new(self)
  def length = j - i + 1

  alias size length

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
  attr_accessor :seed,
                :password_start,
                :password_end,
                :computed_char_chunks,
                :computed_chars_length,
                :generator_step_count

  def initialize(seed, password_start, password_length)
    # password_start += 100_000_000_000_000

    self.password_start = password_start - 1
    self.password_end = password_start + password_length - 1
    self.computed_char_chunks ||= [seed]
    self.computed_chars_length = seed.size
    self.generator_step_count = 0
  end

  def word
    extend! until computed_chars_length >= password_end

    substring_at(password_start, password_end)
  end

  def extend!
    extension_start_index = generator_step_count
    extension_stop_index = extension_start_index + generator_step_count + 1

    extension = substring_at(extension_start_index, extension_stop_index)

    self.computed_chars_length += extension.length
    self.generator_step_count += 1

    computed_char_chunks << extension.reverse
  end

  def substring_at(i, j)
    length = j - i + 1

    thunk = nil
    thunk_index = 0
    string_start_index = 0

    loop do
      thunk = computed_char_chunks[thunk_index]

      break if string_start_index + thunk.size > i

      string_start_index += thunk.size
      thunk_index += 1
    end

    thunk_start_index = i - string_start_index
    thunk_end_index = thunk_start_index + length

    if thunk_end_index - thunk_start_index >= thunk.size
      thunk = CombinedStringThunk.new(thunk, computed_char_chunks[thunk_index + 1])
    end

    SubstringThunk.new(thunk, thunk_start_index, thunk_end_index)
  end
end
