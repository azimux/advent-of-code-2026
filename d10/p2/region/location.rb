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

    def can_move_to
      [
        region[x + 1, y],
        region[x - 1, y],
        region[x, y + 1],
        region[x, y - 1]
      ].compact.reject(&:time_crystal?).to_set
    end

    def time_crystal? = type == TIME_CRYSTAL
    def shelter? = type == SHELTER
    def to_vector = Vector[x, y]
  end
end
