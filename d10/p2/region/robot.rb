class Region
  class Robot
    attr_accessor :region, :location, :target_shelter

    def initialize(region, location, target_shelter:)
      self.target_shelter = target_shelter
      self.region = region
      self.location = location
    end

    def at?(*other_location) = location.to_vector == other_location.to_vector
    def in_shelter? = location.shelter?
    def can_move?(...) = location.can_move?(...)
    def to_xy = location.to_xy
    def move(direction) = self.location = location.send(direction)

    def distance_to_shelter
      dx = location.x - target_shelter.x
      dy = location.y - target_shelter.y

      dx.abs + dy.abs
    end
  end
end
