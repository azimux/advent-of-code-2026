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
      parse(input_data).find_fully_fixed_board
    end
  end

  attr_accessor :rows, :invalid, :damaged_traces

  def initialize(rows)
    self.damaged_traces = Set.new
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

  def cells = rows.flatten
  def each_cell = rows.each { |row| row.each { yield it } }

  def each_damaged_trace
    damaged_traces.each do |cell|
      if cell.invalid?
        self.invalid = true
        return
      end

      # do we maybe want to prioritize stuff that forms a circuit to rule them out?
      yield cell if cell.connected_to_existing_circuit?
    end
  end

  def first_connected_damaged_trace = damaged_traces.find(&:connected_to_existing_circuit?)

  def resolve_deterministic_traces
    previous_unresolved_count = unresolved_count

    loop do
      damaged_traces.dup.each do |cell|
        cell.resolve_deterministic_traces

        damaged_traces.delete(cell) if !cell.damaged_trace?
      end

      new_unresolved_count = unresolved_count
      break if previous_unresolved_count == new_unresolved_count

      previous_unresolved_count = new_unresolved_count
    end

    self.invalid = damaged_traces.any?(&:invalid?)
  end

  def unresolved_count = damaged_traces.size
  def fully_repaired? = damaged_traces.empty?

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
    new_board.damaged_traces = Set.new
    new_board.rows = rows.map { it.map(&:dup) }
    cell_to_fill = new_board[x, y]
    cell_to_fill.value = value

    new_board.wire_up_cells!

    new_board.resolve_deterministic_traces

    unless new_board.invalid?
      new_board.detect_invalid_circuit!(x, y)
    end

    new_board
  end

  def area = @area ||= width * height

  def obstruction_count
    return @obstruction_count if @obstruction_count

    @obstruction_count = 0

    each_cell { @obstruction_count += 1 if it.obstruction? }

    @obstruction_count
  end

  def find_fully_fixed_board(depth = 0)
    cell = first_connected_damaged_trace

    x = cell.x
    y = cell.y

    puts "trying out #{x}, #{y}" if depth.zero?

    cell.each_possible_connected_value do |value|
      new_board = dup_with_cell_filled(value, x, y)

      if new_board.invalid?
        if depth.zero?
          puts "#{Time.now} (#{x}, #{y}) cannot be #{value}"
        end

        next
      end

      return new_board if new_board.fully_repaired?

      $i ||= 0
      $i += 1
      if $i % 100 == 0
        puts "#{Time.now} traversing new board #{$i} depth #{depth} for #{x}, #{y} unresolved #{unresolved_count}"
      end

      fixed_board = new_board.find_fully_fixed_board(depth + 1)
      return fixed_board if fixed_board
    end

    nil
  end

  protected

  def detect_invalid_circuit!(x, y)
    length = 1

    start = cell = self[x, y]

    neighbors = cell.connected_neighbors

    return unless neighbors.size == 2

    last = neighbors.first

    loop do
      to = cell.connected_neighbor_from(last)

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

        damaged_traces << cell if cell.damaged_trace?
      end
    end
  end
end
