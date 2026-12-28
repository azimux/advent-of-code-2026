require_relative "cell"
require_relative "nil"

class Mainboard
  class << self
    def parse(input_data)
      rows = input_data.split.map.with_index do |row_text, y|
        row_text.chars.map.with_index do |char, x|
          Cell.new(char.to_sym, x, y)
        end
      end

      new(rows)
    end

    def parse_fully_fixed_board(input_data)
      parse(input_data).find_fully_fixed_board(true)
    end
  end

  attr_accessor :rows, :invalid

  def initialize(rows)
    self.rows = rows

    wire_up_cells!

    resolve_deterministic_traces
  end

  def width = @width ||= rows.first.size
  def height = @height ||= rows.size
  def invalid? = invalid

  def to_s = rows.map(&:join).join("\n")

  def [](x, y)
    return nil if x.negative? || y.negative?

    rows[y]&.[](x)
  end

  def each_cell = rows.each { |row| row.each { yield it } }

  def each_cheapest_connectable_damaged_trace
    raise "wtf" if invalid?

    # attack here...
    0.upto(width - 1) do |x|
      0.upto(height - 1) do |y|
        cell = self[x, y]

        next unless cell.damaged_trace?

        if cell.invalid?
          self.invalid = true
          return
        end

        # do we maybe want to prioritize stuff that forms a circuit to rule them out?
        yield cell if cell.connected_to_existing_circuit?
      end
    end
  end

  def resolve_deterministic_traces
    raise "wtf" if invalid?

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

  def fully_repaired? = unresolved_count.zero?

  def time_to_print
    time = 0

    each_cell do |cell|
      next unless cell.resolved_trace?

      time += cell.time_to_print
    end

    time
  end

  def dup_with_cell_filled(value, x, y)
    new_board = dup
    new_board.rows = rows.map { it.map(&:dup) }
    new_board[x, y].value = value
    new_board.wire_up_cells!
    new_board.resolve_deterministic_traces
    new_board.detect_invalid_circuit!(x, y)

    new_board
  end

  def area = @area ||= width * height

  def obstruction_count
    return @obstruction_count if @obstruction_count

    @obstruction_count = 0

    each_cell { @obstruction_count += 1 if it.obstruction? }

    @obstruction_count
  end

  def find_fully_fixed_board(initial = false)
    raise "wtf" if invalid?

    each_cheapest_connectable_damaged_trace do |cell|
      x = cell.x
      y = cell.y

      cell.each_possible_connected_value do |value|
        new_board = dup_with_cell_filled(value, x, y)

        if new_board.invalid?
          if initial
            puts "#{Time.now} (#{x}, #{y}) cannot be #{value}"
          end

          break
        end

        return new_board if new_board.fully_repaired?

        $i ||= 0
        $i += 1
        puts "#{Time.now} traversing new board #{$i}" if $i % 100 == 0

        fixed_board = new_board.find_fully_fixed_board
        return fixed_board if fixed_board
      end
    end

    nil
  end

  protected

  def detect_invalid_circuit!(x, y)
    raise "wtf" if invalid?

    length = 1

    start = cell = self[x, y]

    last = cell.neighbors.first

    loop do
      to = cell.neighbor_from(last)

      return unless to
      break if to == start

      last = cell
      cell = to
      length += 1
    end

    if length < area - obstruction_count
      self.invalid = true
    end
  end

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
