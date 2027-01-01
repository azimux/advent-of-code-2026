class Region
  class Robot
    attr_accessor :region, :location

    def initialize(region, location)
      self.region = region
      self.location = location
    end

    def at?(*other_location) = location.to_vector == other_location.to_vector

    def minimum_instructions_to_move_to_shelter(seen = Set.new)
      return 0 if location.shelter?

      seen << location

      possible_moves = location.can_move_to - seen

      case possible_moves.size
      when 1
        self.location = possible_moves.first
        remaining_distance = minimum_instructions_to_move_to_shelter(seen)
        remaining_distance + 1 if remaining_distance
      when 2, 3
        new_robots = possible_moves.map do |move|
          Robot.new(region, move)
        end

        min = new_robots.map do |new_robot|
          new_robot.minimum_instructions_to_move_to_shelter(seen.dup)
        end.compact.min

        min + 1 if min
      end
    end
  end
end
