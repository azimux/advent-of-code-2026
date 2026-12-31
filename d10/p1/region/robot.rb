class Region
  class Robot
    attr_accessor :region, :location

    def initialize(region, location)
      self.region = region
      self.location = location.to_vector
    end

    def at?(*other_location) = location == other_location.to_vector
  end
end
