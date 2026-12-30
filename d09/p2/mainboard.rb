require_relative "array"
require_relative "cell"
require_relative "nil"
require_relative "set"
require_relative "solutions_ractor"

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

    def parse_fully_fixed_board(input_data, solutions_file = nil)
      board = parse(input_data)

      if solutions_file
        board.solutions_ractor = SolutionsRactor.new(solutions_file)

        port = Ractor::Port.new
        board.solutions_ractor.send([:get_values, port])
        values = port.receive

        unless values.empty?
          puts "setting #{values.size} values"
          board.set_values(values, skip_checks: true)
          board.resolve_deterministic_traces

          puts board.to_s(color: true)
        end
      end

      board.repair_board
    end
  end

  attr_accessor :rows,
                :damaged_traces,
                :cell_to_island,
                :solutions_ractor,
                :main,
                :invalid,
                :phase

  def initialize(rows, main: false)
    self.phase = 0
    self.main = main
    self.damaged_traces = Set.new
    self.rows = rows

    wire_up_cells!

    resolve_deterministic_traces if main?
  end

  def width = @width ||= rows.first.size
  def height = @height ||= rows.size
  def invalid? = invalid
  def valid? = !invalid?
  def main? = main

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

        if !cell.damaged_trace?
          if main?
            solutions_ractor&.solution_found(cell.x, cell.y, cell.value)
          end

          damaged_traces.delete(cell)

          if cell.connected_neighbors.size == 2
            detect_invalid_circuit!(cell.x, cell.y)
            return if invalid?
          end
        end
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

  def set_values(coord_to_value, skip_checks: false)
    changed = false

    coord_to_value.each_pair do |(x, y), value|
      cell = self[x, y]

      if cell.value != value
        raise "wtf" unless cell.damaged_trace?

        cell.value = value
        changed = true
      end
    end

    return unless changed

    resolve_deterministic_traces unless skip_checks

    if valid? && !skip_checks
      coord_to_value.each_key do |(x, y)|
        detect_invalid_circuit!(x, y)
      end
    end
  end

  def dup_with_cell_filled(value, x, y)
    dup_with_cells_filled([x, y] => value)
  end

  def dup_with_cells_filled(coord_to_value)
    new_board = dup

    new_board.wire_up_cells!

    new_board.set_values(coord_to_value)

    new_board
  end

  def dup
    super.tap do |new_board|
      new_board.damaged_traces = Set.new
      new_board.rows = rows.map { it.map(&:dup) }
      new_board.main = false
      new_board.solutions_ractor = nil
      new_board.cell_to_island = nil
      new_board.phase = nil
    end
  end

  def area = @area ||= width * height

  def obstruction_count
    return @obstruction_count if @obstruction_count

    @obstruction_count = 0

    each_cell { @obstruction_count += 1 if it.obstruction? }

    @obstruction_count
  end

  def repair_board
    raise "wtf" unless main?
    return self if fully_repaired?

    build_islands!

    unless phase > 0
      puts "Starting phase 1! Patch all islands that only have 1 solution"
      self.phase = 1
    end

    island_to_solutions = {}

    islands_to_process = islands.sort_by(&:size)

    islands_to_process.each.with_index do |island, index|
      puts "construction solutions for island #{index} / #{islands_to_process.size}"

      island_to_solutions[island] = island_to_possible_solutions(island)
    end

    phase_1_completed = true

    island_to_solutions.each_value do |solutions|
      raise "wtf" if solutions.empty?

      if solutions.size == 1
        solution = solutions.first

        solutions_ractor&.send(solution)

        phase_1_completed = false
        set_values(solution)

        raise "wtf" if invalid?
        return self if fully_repaired?
      end
    end

    return repair_board unless phase_1_completed

    # unless phase > 1
    #   puts "phase 1 complete!!"
    #   puts "starting phase 2! Pointlessness!!"
    #   self.phase = 2
    # end

    # solutions = island_to_solutions.values
    #
    # current_attempt = 0
    # total_possible = solutions.map(&:size).inject(:*)
    #
    # solutions.each_combination do |solutions|
    #   puts "trying solution #{current_attempt += 1} of #{total_possible}"
    #
    #   new_board = dup_with_cells_filled(solutions.inject(:merge))
    #   return new_board if new_board.fully_repaired?
    # end

    unless phase > 1
      puts "phase 1 complete!!"
      puts "starting phase 2: trying all possible boards from here"
      self.phase = 2
    end

    find_fully_fixed_board
  end

  def find_fully_fixed_board
    $i ||= 0
    $i += 1
    puts "checking board number #{$i} with #{damaged_traces.size} damaged traces"

    cell = first_connected_damaged_trace

    cell.each_possible_connected_value do |value|
      x = cell.x
      y = cell.y
      new_board = dup_with_cell_filled(value, x, y)

      next if new_board.invalid?
      return new_board if new_board.fully_repaired?

      new_board.find_fully_fixed_board
    end

    nil
  end

  protected

  # disconnected_island is only valid for its x, y values not its cells!!!
  def island_to_possible_solutions(disconnected_island)
    solutions = []

    now_filled = {}
    cell_in_island = nil

    disconnected_island.each do |disconnected_cell|
      x = disconnected_cell.x
      y = disconnected_cell.y

      cell = self[x, y]

      if cell.damaged_trace?
        cell_in_island ||= cell
      else
        now_filled[[x, y]] = cell.value
      end
    end

    island = nil

    if cell_in_island
      island = island_for_xy(cell_in_island.x, cell_in_island.y)
    else
      return now_filled.empty? ? [] : [now_filled]
    end

    cell = island.find(&:connected_to_existing_circuit?)

    x = cell.x
    y = cell.y

    new_island = island.dup
    new_island.delete(cell)

    cell.each_possible_connected_value do |value|
      new_board = dup_with_cell_filled(value, x, y)

      next if new_board.invalid?

      if new_island.empty?
        solutions << { [x, y] => new_board[x, y].value }
      else
        sub_solutions = new_board.island_to_possible_solutions(new_island)

        sub_solutions.each do |sub_solution|
          test_board = new_board.dup_with_cells_filled(sub_solution)

          unless test_board.invalid?
            solutions << sub_solution.merge([x, y] => new_board[x, y].value)
          end
        end
      end
    end

    solutions
  end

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

  def build_islands!
    raise "wtf!" unless main?

    self.cell_to_island = {}

    each_damaged_trace do |cell|
      island = cell_to_island[cell] ||= Set[cell]

      cell.damaged_trace_neighbors.each do |neighbor|
        next unless cell_to_island.key?(neighbor)

        other_island = cell_to_island[neighbor]

        next if other_island == island

        island.merge(other_island)

        other_island.each do |cell_to_move|
          cell_to_island[cell_to_move] = island
        end
      end
    end
  end

  def island_for_xy(x, y)
    cell = self[x, y]

    raise "wtf" unless cell.damaged_trace?

    island = Set.new
    to_process = Set[cell]

    until to_process.empty?
      cell = to_process.pop
      island << cell

      cell.damaged_trace_neighbors.each do |neighbor|
        to_process << neighbor unless island.include?(neighbor)
      end
    end

    island
  end

  def islands = cell_to_island.values.uniq
end
