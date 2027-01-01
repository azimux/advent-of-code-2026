require_relative "vector"
require_relative "array"

require_relative "region/location"
require_relative "region/robot"
require_relative "non_immediate_wrapper"

class Region
  ROBOT = :

  ALL_DIRECTIONS = [
    DOWN = :down,
    RIGHT = :right,
    LEFT = :left,
    UP = :up
  ].freeze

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

  attr_accessor :rows, :robots, :move_count, :robot_state_to_move_count, :winning_move_count

  def initialize(width, height, time_crystals:, shelters:, robots:)
    self.robot_state_to_move_count = {}
    self.winning_move_count = NonImmediateWrapper.new(nil)
    self.move_count = 0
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

  def min_moves_to_shelter_all_robots
    unless winning_move_count.nil?
      return nil if move_count >= winning_move_count
    end

    if all_robots_in_shelter?
      winning_move_count.update(move_count)
      return move_count
    end

    ALL_DIRECTIONS.select do |direction|
      robots.any? { it.can_move?(direction) }
    end.map do |direction|
      dup_with_move(direction)
    end.select do |new_region|
      new_region_state = new_region.robot_state

      existing_move_count = robot_state_to_move_count[new_region_state]

      if existing_move_count.nil? || new_region.move_count < existing_move_count
        robot_state_to_move_count[new_region_state] = new_region.move_count
      end
    end.map(&:min_moves_to_shelter_all_robots).compact.min
  end

  def dup_with_move(direction)
    dup.tap do |new_region|
      new_region.robots = robots.map do |robot|
        if robot.can_move?(direction)
          robot.dup.tap { it.move(direction) }
        else
          robot
        end
      end

      new_region.move_count += 1
    end
  end

  def robot_state = robots.map(&:to_xy).flatten
  def all_robots_in_shelter? = robots.all?(&:in_shelter?)
end
