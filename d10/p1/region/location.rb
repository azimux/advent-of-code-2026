class Region
  class Location
    PATH = :" "
    SHELTER = :
    TIME_CRYSTAL = :░

    attr_accessor :x, :y, :type

    def initialize(x, y)
      self.x = x
      self.y = y
      self.type = PATH
    end

    def shelter! = self.type = SHELTER
    def time_crystal! = self.type = TIME_CRYSTAL
    def to_s = type
  end
end
