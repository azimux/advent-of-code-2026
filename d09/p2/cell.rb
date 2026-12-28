class Mainboard
  class Cell
    ALL_CONNECTED_VALUES = [:L, :|, :J, :F, :-, :"7",].freeze
    ALL_DIRECTIONS = [:up, :right, :down, :left].freeze

    attr_accessor :value, :x, :y, :up, :down, :left, :right

    def initialize(value, x, y)
      self.value = value
      self.x = x
      self.y = y
    end

    def known_connected_directions
      connects = []

      connects << :up if up.known_connects_down?
      connects << :right if right.known_connects_left?
      connects << :down if down.known_connects_up?
      connects << :left if left.known_connects_right?

      connects
    end

    def damaged_trace_neighbors
      neighbors = []

      neighbors << up if up&.damaged_trace?
      neighbors << right if right&.damaged_trace?
      neighbors << down if down&.damaged_trace?
      neighbors << left if left&.damaged_trace?

      neighbors
    end

    def connected_neighbors
      known_connected_directions.map { send(it) }.compact
    end

    def connected_neighbor_from(exclude)
      (connected_neighbors - [exclude]).first
    end

    def non_connectable_directions
      does_not_connect = []

      does_not_connect << :up if up.known_does_not_connect_down?
      does_not_connect << :right if right.known_does_not_connect_left?
      does_not_connect << :down if down.known_does_not_connect_up?
      does_not_connect << :left if left.known_does_not_connect_right?

      does_not_connect
    end

    def invalid?
      if damaged_trace?
        known_connected_directions.size > 2 || non_connectable_directions.size > 2
      end
    end

    def connected_to_existing_circuit?
      up.known_connects_down? ||
        right.known_connects_left? ||
        down.known_connects_up? ||
        left.known_connects_right?
    end

    def directions_to_value(directions)
      case directions
      in :up, :right then :L
      in :up, :down then :|
      in :up, :left then :J
      in :right, :down then :F
      in :right, :left then :-
      in :down, :left then :"7"
      end
    end

    def resolve_deterministic_traces
      connects = known_connected_directions

      if connects.size == 2
        self.value = directions_to_value(connects)
        return
      end

      does_not_connect = non_connectable_directions

      if does_not_connect.size == 2
        self.value = case does_not_connect
                     in :up, :right then :"7"
                     in :up, :down then :-
                     in :up, :left then :F
                     in :right, :down then :J
                     in :right, :left then :|
                     in :down, :left then :L
                     end
      end
    end

    def known_connects_down?
      value == :| || value == :F || value == :"7"
    end

    def known_connects_up?
      value == :| || value == :L || value == :J
    end

    def known_connects_left?
      value == :- || value == :"7" || value == :J
    end

    def known_connects_right?
      value == :- || value == :L || value == :F
    end

    def known_does_not_connect_down?
      value == :- || value == :J || value == :L || value == :"#"
    end

    def known_does_not_connect_up?
      value == :- || value == :F || value == :"7" || value == :"#"
    end

    def known_does_not_connect_left?
      value == :| || value == :L || value == :F || value == :"#"
    end

    def known_does_not_connect_right?
      value == :| || value == :"7" || value == :J || value == :"#"
    end

    def obstruction? = value == :"#"
    def trace? = value != :"#"
    def damaged_trace? = value == :"."
    def resolved_trace? = trace? && !damaged_trace?
    def to_s = value.to_s
    def inspect = to_s
    def time_to_print = positionless_milliseconds * position_factor

    def each_possible_connected_value
      known_connected_directions => [direction]

      possible_other_directions = ALL_DIRECTIONS - [direction, *non_connectable_directions]

      possible_other_directions.each do |other_direction|
        yield directions_to_value(ALL_DIRECTIONS & [direction, other_direction])
      end
    end

    private

    def position_factor
      1 + y + (1000 * x)
    end

    def positionless_milliseconds
      case value
      when :| then 2
      when :- then 3
      when :F then 5
      when :"7" then 7
      when :L then 11
      when :J then 13
      else raise "unexpected #{value}"
      end
    end
  end
end
