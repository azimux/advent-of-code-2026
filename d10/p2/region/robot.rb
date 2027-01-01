class Region
  class Robot
    attr_accessor :region, :location

    def initialize(region, location)
      self.region = region
      self.location = location
    end

    def at?(*other_location) = location.to_vector == other_location.to_vector
    def in_shelter? = location.shelter?
    def can_move?(...) = location.can_move?(...)
    def to_xy = location.to_xy

    def move(direction) = self.location = location.send(direction)
  end
end
