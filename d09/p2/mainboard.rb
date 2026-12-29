require_relative "cell"
require_relative "nil"
require_relative "solutions_ractor"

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

    def parse_fully_fixed_board(input_data, solutions_file = nil)
      board = parse(input_data)

      if solutions_file
        board.solutions_ractor = SolutionsRactor.new(solutions_file)

        port = Ractor::Port.new
        board.solutions_ractor.send([:get_values, port])
        values = port.receive

        unless values.empty?
          puts "setting #{values.size} values"
          board.set_values(values)
        end
      end

      if board.fully_repaired?
        board
      else
        board.find_fully_fixed_board
      end
    end
  end

  attr_accessor :rows, :invalid, :damaged_traces, :cell_to_island, :solutions_ractor

  def initialize(rows)
    self.damaged_traces = Set.new
    self.rows = rows

    wire_up_cells!

    resolve_deterministic_traces

    build_islands!
  end

  def width = @width ||= rows.first.size
  def height = @height ||= rows.size
  def invalid? = invalid

  def to_s
    rows.map.with_index do |row, row_index|
      row.map.with_index do |cell, column_index|
        if cell.obstruction? || (row_index + column_index).odd?
          "\e[0;35m#{cell}\e[0m"
        else
          "\e[0;32m#{cell}\e[0m"
        end
      end
    end.map(&:join).join("\n")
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

  def set_values(coord_to_value)
    changed = false

    coord_to_value.each_pair do |(x, y), value|
      cell = self[x, y]

      unless cell.damaged_trace?
        binding.irb
      end

      if cell.value != value

        cell.value = value
        changed = true
      end
    end

    return unless changed

    resolve_deterministic_traces
    build_islands!

    unless invalid?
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
    new_board.damaged_traces = Set.new
    new_board.rows = rows.map { it.map(&:dup) }

    new_board.wire_up_cells!

    new_board.set_values(coord_to_value)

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
    $i ||= 0
    if $i % 10 == 0
      puts "#{Time.now} traversing new board #{$i} depth #{depth} unresolved #{unresolved_count}"
    end
    $i += 1

    island_to_solutions = {}

    islands_to_process = islands.sort_by(&:size)

    unless depth.zero?
      islands_to_process = [islands_to_process.first]
    end

    islands_to_process.each.with_index do |island, index|
      if depth == 0
        puts "working on island #{index} / #{islands_to_process.size}"
      end

      solutions = island_to_possible_solutions(island)

      if solutions.size == 1
        solution = solutions.first

        if depth == 0
          solutions_ractor&.send(solution)
        end

        set_values(solution)

        if invalid?
          if depth == 0
            binding.irb
          end

          return nil
        end
        return self if fully_repaired?
      elsif depth.zero?
        island_to_solutions[island] = solutions
      end
    end

    if island_to_solutions.empty?
      if depth.zero?
        binding.irb
      end
      return
    end

    solutions = island_to_solutions.to_a.min_by { |a| a.last.size }.last

    candidates = []

    solutions.each.with_index do |solution, index|
      if index == solutions.size - 1
        if depth == 0
          puts "must be true:"
          pp solution

          solutions_ractor&.send(solution)
          set_values(solution)

          if invalid?
            binding.irb
            raise "wtf"
          end
          return self if fully_repaired?
        end
      end

      new_board = dup_with_cells_filled(solution)

      next if new_board.invalid?
      return new_board if new_board.fully_repaired?

      fixed_board = new_board.find_fully_fixed_board(depth + 1)
      return fixed_board if fixed_board

      candidates << solution
    end

    if depth == 0
      if candidates.size == 1
        puts "yay found a new solution!"
        solutions_ractor&.send(candidates.first)
      end
    end

    binding.irb

    if depth.zero?
      binding.irb
      find_fully_fixed_board(1)
    end
  end

  protected

  # disconnected_island is only valid for its x, y values not its cells!!!
  def island_to_possible_solutions(disconnected_island)
    solutions = []

    now_filled = {}

    disconnected_island.each do |disconnected_cell|
      x = disconnected_cell.x
      y = disconnected_cell.y

      cell = self[x, y]

      unless cell.damaged_trace?
        now_filled[[x, y]] = cell.value
      end
    end

    island = nil
    disconnected_island.each do |disconnected_cell|
      island = island_for(disconnected_cell.x, disconnected_cell.y)
      break if island
    end

    unless island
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
          solutions << sub_solution.merge([x, y] => new_board[x, y].value)
        end
      end
    end

    solutions
  end

  # figure out if htis is triggering an invalid state hmmm....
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

  def island_for(x, y)
    cell_to_island[self[x, y]]
  end

  def build_islands!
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

  def islands = cell_to_island.values.uniq
end
