class Region
  class Location
    PATH = :" "
    SHELTER = :
    TIME_CRYSTAL = :░

    attr_accessor :x, :y, :type, :region

    def initialize(region, x, y)
      self.region = region
      self.x = x
      self.y = y
      self.type = PATH
    end

    def shelter! = self.type = SHELTER
    def time_crystal! = self.type = TIME_CRYSTAL
    def to_s = type

    def can_move?(direction) = !send(direction).time_crystal?

    def up = region[x, y - 1]
    def right = region[x + 1, y]
    def left = region[x - 1, y]
    def down = region[x, y + 1]

    def time_crystal? = type == TIME_CRYSTAL
    def shelter? = type == SHELTER
    def to_vector = Vector[x, y]
    def to_xy = [x, y]
  end
end
