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

      new(rows, main: true)
    end
  end

  attr_accessor :rows, :damaged_traces

  def initialize(rows, main: false)
    self.damaged_traces = Set.new
    self.rows = rows

    wire_up_cells!

    resolve_deterministic_traces
  end

  def width = @width ||= rows.first.size
  def height = @height ||= rows.size

  def to_s(color: false)
    rows.map do |row|
      row.map { it.to_s(color:) }.join
    end.join("\n")
  end

  def [](x, y)
    return nil if x.negative? || y.negative?

    rows[y]&.[](x)
  end

  def cells = rows.flatten
  def each_cell = rows.each { |row| row.each { yield it } }

  def each_damaged_trace
    damaged_traces.each { yield it }
  end

  def first_connected_damaged_trace = damaged_traces.find(&:connected_to_existing_circuit?)

  def resolve_deterministic_traces
    previous_unresolved_count = unresolved_count

    loop do
      damaged_traces.dup.each do |cell|
        cell.resolve_deterministic_traces

        if cell.damaged_trace?
          possible_values = cell.possible_connected_values.reject do |value|
            would_result_in_invalid_circuit?(cell.x, cell.y, value)
          end

          if possible_values.size == 1
            set_values({ [cell.x, cell.y] => possible_values.first })
          end
        else
          damaged_traces.delete(cell)
        end
      end

      new_unresolved_count = unresolved_count
      break if previous_unresolved_count == new_unresolved_count

      previous_unresolved_count = new_unresolved_count
    end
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

  def set_values(coord_to_value)
    coord_to_value.each_pair do |(x, y), value|
      cell = self[x, y]

      if cell.value != value
        raise "wtf" unless cell.damaged_trace?

        cell.value = value
      end
    end
  end

  def area = @area ||= width * height

  def obstruction_count
    return @obstruction_count if @obstruction_count

    @obstruction_count = 0

    each_cell { @obstruction_count += 1 if it.obstruction? }

    @obstruction_count
  end

  protected

  def would_result_in_invalid_circuit?(x, y, value)
    length = 1

    cell = self[x, y]

    raise unless cell.damaged_trace?

    cell.value = value
    neighbors = cell.connected_neighbors

    return false unless neighbors.size == 1

    to = neighbors.first
    last = cell

    loop do
      if to.damaged_trace?
        if length > 2
          if cell.known_and_possible_neighbors.include?(to)
            return length < area - obstruction_count
          end
        end

        return false
      end

      break if to == cell

      next_last = to
      to = to.neighbor_from(last)

      last = next_last
      length += 1
    end

    length < area - obstruction_count
  ensure
    cell.value = :"."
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

  def islands = cell_to_island.values.uniq
end
