class NilClass
  def known_does_not_connect_down? = true
  def known_does_not_connect_up? = true
  def known_does_not_connect_left? = true
  def known_does_not_connect_right? = true
  def known_connects_down? = false
  def known_connects_up? = false
  def known_connects_left? = false
  def known_connects_right? = false
end

class Mainboard
  class Cell
    attr_accessor :value, :x, :y, :up, :down, :left, :right

    def initialize(value, x, y)
      self.value = value
      self.x = x
      self.y = y
    end

    def resolve_deterministic_traces
      connects = []

      connects << :up if up.known_connects_down?
      connects << :right if right.known_connects_left?
      connects << :down if down.known_connects_up?
      connects << :left if left.known_connects_right?

      if connects.size == 2
        self.value = case connects
                     in :up, :right then :L
                     in :up, :down then :|
                     in :up, :left then :J
                     in :right, :down then :F
                     in :right, :left then :-
                     in :down, :left then :"7"
                     end
        return
      end

      does_not_connect = []

      does_not_connect << :up if up.known_does_not_connect_down?
      does_not_connect << :right if right.known_does_not_connect_left?
      does_not_connect << :down if down.known_does_not_connect_up?
      does_not_connect << :left if left.known_does_not_connect_right?

      if does_not_connect.size == 2
        self.value = case does_not_connect
                     in :up, :right then :"7"
                     in :up, :down then :-
                     in :up, :left then :F
                     in :right, :down then :J
                     in :right, :left then :|
                     in :down, :left then :L
                     end
      end
    end

    def known_connects_down?
      value == :| || value == :F || value == :"7"
    end

    def known_connects_up?
      value == :| || value == :L || value == :J
    end

    def known_connects_left?
      value == :- || value == :"7" || value == :J
    end

    def known_connects_right?
      value == :- || value == :L || value == :F
    end

    def known_does_not_connect_down?
      value == :- || value == :J || value == :L || value == :"#"
    end

    def known_does_not_connect_up?
      value == :- || value == :F || value == :"7" || value == :"#"
    end

    def known_does_not_connect_left?
      value == :| || value == :L || value == :F || value == :"#"
    end

    def known_does_not_connect_right?
      value == :| || value == :"7" || value == :J || value == :"#"
    end

    def trace? = value != :"#"
    def damaged_trace? = value == :"."
    def resolved_trace? = trace? && !damaged_trace?
    def to_s = value.to_s
    def inspect = to_s
    def time_to_print = positionless_milliseconds * position_factor

    private

    def position_factor
      1 + y + (1000 * x)
    end

    def positionless_milliseconds
      case value
      when :| then 2
      when :- then 3
      when :F then 5
      when :"7" then 7
      when :L then 11
      when :J then 13
      else raise "unexpected #{value}"
      end
    end
  end

  attr_accessor :rows

  def initialize(input_data)
    rows = input_data.split.map.with_index do |row_text, y|
      row_text.chars.map.with_index do |char, x|
        Cell.new(char.to_sym, x, y)
      end
    end

    self.rows = rows

    wire_up_cells!

    resolve_deterministic_traces
  end

  def to_s = rows.map(&:join).join("\n")

  def [](x, y)
    return nil if x.negative? || y.negative?

    rows[y]&.[](x)
  end

  def each_cell = rows.each { |row| row.each { yield it } }

  def resolve_deterministic_traces
    previous_unresolved_count = unresolved_count

    loop do
      each_cell { it.resolve_deterministic_traces if it.damaged_trace? }
      new_unresolved_count = unresolved_count
      break if previous_unresolved_count == new_unresolved_count

      previous_unresolved_count = new_unresolved_count
    end
  end

  def unresolved_count
    count = 0

    each_cell do |cell|
      count += 1 if cell.damaged_trace?
    end

    count
  end

  def time_to_print
    time = 0

    each_cell do |cell|
      next unless cell.resolved_trace?

      time += cell.time_to_print
    end

    time
  end

  private

  def wire_up_cells!
    rows.each do |row|
      row.each do |cell|
        x = cell.x
        y = cell.y

        cell.up = self[x, y - 1]
        cell.down = self[x, y + 1]
        cell.left = self[x - 1, y]
        cell.right = self[x + 1, y]
      end
    end
  end
end
