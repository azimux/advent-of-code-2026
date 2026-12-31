require_relative "region/location"
require_relative "vector"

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
        Location.new(x, y)
      end
    end

    time_crystals.each { self[it].time_crystal! }
    shelters.each { self[it].shelter! }

    robots.each { add_robot(it) }
  end

  def [](...)
    x, y = to_xy(...)

    return nil if x.negative? || y.negative?

    rows[y]&.[](x)
  end

  def add_robot(...) = robots << to_vector(...)

  def robot_at?(*)
    robots.include?(to_vector(*))
  end

  def to_xy(*args)
    args = args.flatten

    case args
    in [Vector] then args.first.to_a
    in Integer, Integer then args
    end
  end

  def to_vector(*args)
    case args.flatten
    in [Vector] then args.first
    in Integer => x, Integer => y then Vector[x, y]
    end
  end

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
end
