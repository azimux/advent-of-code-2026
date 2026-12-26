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
  end
  attr_accessor :rows

  def initialize(rows)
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
