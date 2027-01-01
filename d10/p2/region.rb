require_relative "vector"
require_relative "array"

require_relative "region/location"
require_relative "region/robot"

class Region
  ROBOT = :

  class << self
    def parse(input_data)
      rows = input_data.split

      width = rows.first.size
      height = rows.size

      time_crystals = []
      shelters = []
      robots = []

      rows.each.with_index do |row_text, y|
        row_text.chars.map.with_index do |char, x|
          {
            "#" => time_crystals,
            "S" => shelters,
            "@" => robots
          }[char]&.<<([x, y])
        end
      end

      new(width, height, time_crystals:, shelters:, robots:)
    end
  end

  attr_accessor :rows, :robots

  def initialize(width, height, time_crystals:, shelters:, robots:)
    self.robots = []
    self.rows = height.times.map do |y|
      width.times.map do |x|
        Location.new(self, x, y)
      end
    end

    time_crystals.each { self[it].time_crystal! }
    shelters.each { self[it].shelter! }

    robots.each { add_robot(self[it]) }
  end

  def [](*args)
    x, y = args.to_xy

    return nil if x.negative? || y.negative?

    rows[y]&.[](x)
  end

  def add_robot(...) = robots << Robot.new(self, ...)
  def robot_at?(...) = robots.any? { it.at?(...) }

  def to_s
    return super if @in_to_s

    old_in_to_s = @in_to_s

    @in_to_s = true

    rows.map.with_index do |row, y|
      row.map.with_index do |location, x|
        robot_at?(x, y) ? ROBOT : location.to_s
      end.join
    end.join("\n")
  ensure
    @in_to_s = old_in_to_s
  end

  def minimum_instructions_to_move_all_robots_to_shelters
    robots.sum(&:minimum_instructions_to_move_to_shelter)
  end
end
