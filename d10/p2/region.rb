require_relative "vector"
require_relative "array"

require_relative "region/location"
require_relative "region/robot"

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

    def compute_min_instructions!(region)
      winning_move_count = nil
      robot_state_to_move_count = {}

      work_queue = Queue.new
      work_queue << region

      until work_queue.empty?
        region = work_queue.pop

        unless winning_move_count.nil?
          next if region.move_count >= winning_move_count
        end

        if region.all_robots_in_shelter?
          winning_move_count = region.move_count
          next
        end

        current_robot_state = region.robot_state
        existing_move_count = robot_state_to_move_count[current_robot_state]

        if existing_move_count.nil? || region.move_count < existing_move_count
          robot_state_to_move_count[current_robot_state] = region.move_count

          ALL_DIRECTIONS.each do |direction|
            if region.robots.any? { it.can_move?(direction) }
              work_queue << region.dup_with_move(direction)
            end
          end
        end
      end

      winning_move_count
    end
  end

  attr_accessor :rows,
                :robots,
                :move_count,
                :winning_move_count

  def initialize(width, height, time_crystals:, shelters:, robots:)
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

  def min_moves_to_shelter_all_robots = self.class.compute_min_instructions!(self)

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
