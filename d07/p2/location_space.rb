require_relative "vector"
require_relative "array"

class LocationSpace
  class << self
    def parse(instructions_text)
      instructions_text = instructions_text.split("\n").sort.join("\n")

      location_space = new(instructions_text)

      instructions_text.split("\n").each do |instruction_text|
        int_regex = /([-+]?\d+)/
        label_regex = /([A-Z]+)/
        vector_regex = /#{int_regex},#{int_regex}/

        case instruction_text
        when /\A#{label_regex} is at #{vector_regex}\z/
          label = $1.to_sym
          location_space.resolve_label(label, Coordinates[$2.to_i, $3.to_i])
        when /\A#{label_regex} is #{vector_regex} from #{label_regex}\z/
          to = $1.to_sym
          vector = Vector[$2.to_i, $3.to_i]
          from = $4.to_sym

          RelativeInstruction.create(location_space, from, vector, to)
        when /\A#{label_regex} is between #{label_regex} and #{label_regex}\z/
          center = $1.to_sym
          outer1 = $2.to_sym
          outer2 = $3.to_sym

          BetweenInstruction.create(location_space, center, [outer1, outer2])
        else
          binding.irb
          raise "not sure how to parse #{instruction_text}"
        end
      end

      location_space
    end

    def generate_label
      @last_label_id ||= 0

      @last_label_id += 1

      :"GENERATED_LABEL_#{@last_label_id}"
    end
  end

  attr_accessor :label_to_location,
                :label_to_instructions,
                :aliases,
                :original_instructions,
                :final_instructions,
                :needs_resolution

  def initialize(original_instructions)
    self.needs_resolution = Set.new
    self.original_instructions = original_instructions
    self.label_to_location = {}
    self.label_to_instructions = {}
    self.aliases = []
  end

  def instruction_created(instruction)
    # $i ||= 0
    # $i += 1
    #
    # debugger if $i > 5_000

    instruction.labels.each do |label|
      instructions = label_to_instructions[label] ||= []
      instructions << instruction

      instructions.each do |i|
        needs_resolution << i unless i.resolved?
      end
    end
  end

  def instruction_resolved(instruction)
    # Keep instructions somewhere to check for aliases!!
    # I don't think we should remove the between instructions, right?
    instruction.labels.each do |label|
      next unless label_to_instructions.key?(label)

      # instructions = label_to_instructions[label]
      # instructions.delete(instruction)

      # puts "deleting #{instruction}"

      # label_to_instructions.delete(label) if instructions.empty?
    end
  end

  def resolve_label(label, coords)
    if label_to_location.key?(label)
      raise "wtf already resolved!"
    end

    (label_to_aliases[label] || [label]).each do |label|
      label_to_location[label] = coords

      instructions_to_resolve = label_to_instructions[label]
      instructions_to_resolve&.each do |i|
        needs_resolution << i
      end
    end

    location_to_label = label_to_location.keys.group_by { |k| label_to_location[k] }

    location_to_label.each_pair do |location, labels|
      next unless labels.size > 1

      labels = labels.to_set

      aliases = label_to_aliases[label]

      labels.each do |other_label|
        next if other_label == label

        if coordinates_of(other_label) == coords
          unless aliases&.include?(other_label)
            alias_found(label, other_label)
          end
        end
      end
    end
  end

  def coordinates_of(label) = label_to_location[label]

  def [](label)
    answer = coordinates_of(label)

    return answer if answer

    loop do
      old_needs_resolution = needs_resolution.dup
      needs_resolution.clear

      create_all_missing_relative_instructions
      create_hidden_between_commands
      old_needs_resolution.each(&:attempt_to_resolve)

      answer = coordinates_of(label)

      break if answer

      # $i ||= 0
      # $i += 1
      #
      # debugger if $i > 100

      puts "needs res: #{needs_resolution.size} old needs res: #{old_needs_resolution.size}"

      break if needs_resolution.empty?
      break if old_needs_resolution == needs_resolution.dup
    end

    answer = coordinates_of(label)

    return answer if answer

    look_for_answer_in_simplified_location_space(label)
  end

  def instructions_for_label(label) = label_to_instructions[label] || []

  def alias_found(from, to)
    alias_pair = Set[from, to]
    return if aliases.include?(alias_pair)

    aliases << alias_pair

    from_coords = coordinates_of(from)
    to_coords = coordinates_of(to)

    return if from_coords && to_coords
    return if from_coords.nil? && to_coords.nil?

    if from_coords
      resolve_label(to, from_coords)
    else
      resolve_label(from, to_coords)
    end
  end

  def label_to_aliases
    aliases.uniq!

    label_to_aliases = {}

    aliases.map(&:to_a).each do |(from, to)|
      from_set = label_to_aliases[from] ||= Set[from]
      to_set = label_to_aliases[to] ||= Set[to]

      new_set = from_set + to_set

      new_set.each do |label|
        label_to_aliases[label] = new_set
      end
    end

    label_to_aliases
  end

  def to_s
    "resolved labels: #{label_to_location.size} instructions: #{label_to_instructions.size}"
  end

  def create_hidden_between_commands
    label_to_instructions.values.flatten.select do |instruction|
      if instruction.is_a?(RelativeInstruction)
        from = instruction.from_reachable_relative_instructions
        to = instruction.to_reachable_relative_instructions

        [*to, *from].each do |other_instruction|
          next if instruction == other_instruction

          connection_point = (instruction.labels & other_instruction.labels).first

          raise "wtf" unless connection_point

          # one delta is twice the other
          # A B
          # A   Y
          possible_existing_instructions = label_to_instructions[connection_point]
          possible_existing_instructions = possible_existing_instructions.select do |instruction|
            instruction.is_a?(BetweenInstruction)
          end

          new_instruction_labels = [*other_instruction.labels, *instruction.labels].to_set

          if possible_existing_instructions.none? { it.labels.to_set == new_instruction_labels }
            # have same deltas
            #   A B
            # X A
            if other_instruction.vector == instruction.vector &&
               other_instruction.from != instruction.from &&
               other_instruction.to != instruction.to
              outer = new_instruction_labels - Set[connection_point]

              BetweenInstruction.create(self, connection_point, outer)
              next
            end

            if instruction.vector == other_instruction.vector * 2
              small = other_instruction
              large = instruction
            elsif instruction.vector * 2 == other_instruction.vector
              small = instruction
              large = other_instruction
            else
              small = large = nil
            end

            if small
              center = if small.from == large.from
                         small.to
                       elsif small.to == large.to
                         small.from
                       end

              if center
                BetweenInstruction.create(self, center, large.labels)
              end
            end
          end
        end
      end
    end
  end

  def between_instruction_by_labels(labels)
    label_to_instructions.values.flatten.select do |instruction|
      if instruction.is_a?(BetweenInstruction)
        return instruction if instruction.labels.sort == labels
      end
    end

    nil
  end

  def all_instructions = label_to_instructions.values.flatten.map(&:to_s).uniq.sort

  def create_all_missing_relative_instructions
    labels = label_to_aliases.values.uniq.map(&:max)

    labels.pairs do |a, b|
      a_coords = coordinates_of(a)
      next unless a_coords

      b_coords = coordinates_of(b)
      next unless b_coords

      instructions = label_to_instructions[a].select { it.is_a?(RelativeInstruction) }

      if instructions.none? { |instruction| instruction.labels.to_set == Set[a, b] }
        vector = b_coords - a_coords
        RelativeInstruction.create(self, a, vector, b)
      end
    end
  end

  def look_for_answer_in_simplified_location_space(label)
    alias_map = label_to_aliases.transform_values(&:max)

    new_instructions = []

    label_to_location.each_pair do |label, location|
      label = alias_map[label] || label
      new_instructions << "#{label} is at #{location}"
    end

    label_to_instructions.each_value do |instructions|
      instructions.each do |instruction|
        new_instructions << instruction.to_s(alias_map)
      end
    end

    new_instructions.uniq!

    puts "retrying with #{new_instructions.size} instructions"

    new_location_space = LocationSpace.parse(new_instructions.join("\n"))

    if original_instructions.split("\n").sort == new_instructions.sort
      self.final_instructions = new_location_space.original_instructions
    else
      answer = new_location_space[alias_map[label] || label]
      self.final_instructions = new_location_space.final_instructions
    end

    answer
  end
end

class Instruction
  class << self
    def create(location_space, ...)
      return if exists?(location_space, ...)

      instruction = new(location_space, ...)

      location_space.instruction_created(instruction)

      instruction.attempt_to_resolve

      instruction
    end
  end

  attr_accessor :location_space

  def initialize(location_space) = self.location_space = location_space
  def coordinates_of(label) = location_space.coordinates_of(label)
  def resolved? = labels.all? { coordinates_of(it) }
  def inspect(...) = to_s(...)
end

class RelativeInstruction < Instruction
  class << self
    def create(*args, skip_stitch_up: false)
      return if exists?(*args)

      location_space, from, vector, to = args

      if vector.zero?
        debugger if from == to
        raise "wtf" if from == to

        location_space.alias_found(from, to)

        nil
      else
        stitch_up(*args) unless skip_stitch_up
        super(*args) unless exists?(*args)
      end
    end

    def exists?(location_space, from, _vector, to)
      candidates = location_space.label_to_instructions[from]&.select do |candidate|
        candidate.is_a?(RelativeInstruction)
      end

      candidates&.any? { it.labels.to_set == Set[from, to] }
    end

    # A->B +3,0
    # X->Y +5,0
    #
    # add new relative instruction A->X 0,+2, let's derive A->Y instruction
    #
    # A->B..
    # ......
    # X--->Y
    #
    # result: A->Y +5,+2

    # A->B +3,0
    # Y->X -5,0
    # added A->X
    #
    # A->B..
    # ......
    # X--->Y
    #
    # New relative instruction A->X 0,+2
    # result: A->Y +5,+2
    #
    # TODO: Does this need to consider resolved instructions anymore??
    def stitch_up(location_space, from, vector, to)
      from_instructions = location_space.label_to_instructions[from]
      from_instructions = from_instructions&.select { it.is_a?(RelativeInstruction) }

      from_instructions&.each do |from_instruction|
        from_instruction.labels.partition { it == from } => [connection_point], [new_from]

        delta1 = vector
        delta2 = from_instruction.delta_for(new_from, connection_point)

        new_delta = delta1 + delta2
        next if new_delta.zero?

        RelativeInstruction.create(location_space, new_from, new_delta, to, skip_stitch_up: true)
      end

      to_instructions = location_space.label_to_instructions[to]
      to_instructions = to_instructions&.select { it.is_a?(RelativeInstruction) }

      to_instructions&.each do |to_instruction|
        to_instruction.labels.partition { it == to } => [connection_point], [new_to]

        delta1 = vector
        delta2 = to_instruction.delta_for(connection_point, new_to)

        new_delta = delta1 + delta2
        next if new_delta.zero?

        RelativeInstruction.create(location_space, from, new_delta, new_to, skip_stitch_up: true)
      end
    end
  end

  attr_accessor :from, :vector, :to

  def initialize(location_space, from, vector, to)
    super(location_space)

    y = vector.y

    if y.negative? || (y.zero? && vector.x.negative?)
      from, to = to, from
      vector = -vector
    end

    self.from = from
    self.to = to
    self.vector = vector
  end

  def labels = [from, to]

  def attempt_to_resolve
    return if resolved?

    from_coords = coordinates_of(from)

    if from_coords
      location_space.instruction_resolved(self)
      location_space.resolve_label(to, from_coords + vector)
    else
      to_coords = coordinates_of(to)

      if to_coords
        location_space.instruction_resolved(self)
        location_space.resolve_label(from, to_coords - vector)
      end
    end

    check_for_aliases unless resolved?
  end

  def delta_for(from, to)
    if from == self.from && to == self.to
      vector
    elsif from == self.to && to == self.from
      -vector
    else
      debugger
      raise "wtf"
    end
  end

  def from_reachable_relative_instructions = reachable_relative_instructions(from)
  def to_reachable_relative_instructions = reachable_relative_instructions(to)

  def to_s(alias_map = nil)
    if alias_map
      RelativeInstruction.new(nil,
                              alias_map[from] || from,
                              vector,
                              alias_map[to] || to).to_s
    else
      "#{to} is #{vector} from #{from}"
    end
  end

  def reachable_relative_instructions(label)
    location_space.instructions_for_label(label).select do |instruction|
      instruction != self && instruction.is_a?(RelativeInstruction)
    end.to_set
  end

  def check_for_aliases
    from_instructions = reachable_relative_instructions(from)

    from_instructions.each do |from_instruction|
      if from_instruction.from == from
        if from_instruction.vector == vector
          location_space.alias_found(to, from_instruction.to)
        end
      end
    end

    to_instructions = reachable_relative_instructions(to)

    to_instructions.each do |to_instruction|
      if to_instruction.to == to
        if to_instruction.vector == vector
          location_space.alias_found(from, to_instruction.from)
        end
      end
    end
  end
end

class BetweenInstruction < Instruction
  class << self
    def exists?(location_space, center, outer)
      candidates = location_space.label_to_instructions[center]&.select do |candidate|
        candidate.is_a?(BetweenInstruction)
      end

      candidates&.any? { it.center == center && it.outer == outer.to_set }
    end
  end

  attr_accessor :center, :outer

  def initialize(location_space, center, outer)
    outer = outer.to_set

    raise ArgumentError if center.nil?
    raise ArgumentError if outer.any?(&:nil?)

    raise ArgumentError unless outer.size == 2
    raise ArgumentError if outer.reduce(:==)

    super(location_space)

    self.center = center
    self.outer = outer
  end

  def labels = [*outer.sort, center]

  def unresolved_count = labels.map { coordinates_of(it) }.count(&:nil?)

  def attempt_to_resolve
    return if resolved?

    a, c = outer.sort
    b = center

    a_coords = coordinates_of(a)
    b_coords = coordinates_of(b)
    c_coords = coordinates_of(c)

    case unresolved_count
    when 0
      location_space.instruction_resolved(self)
    when 1
      if b_coords
        if a_coords
          delta = b_coords - a_coords

          RelativeInstruction.create(location_space, b, delta, c)
        elsif c_coords
          delta = b_coords - c_coords

          RelativeInstruction.create(location_space, b, delta, a)
        end
      else
        delta = c_coords - a_coords

        RelativeInstruction.create(location_space, a, delta / 2, b)
      end
    when 2
      # if we know A and there's a relative instruction between B and C, we can resolve!
      # if a_coords
      #   b_instructions = location_space.instructions_for_label(b)
      #   c_instructions = location_space.instructions_for_label(c)
      #
      #   r = (b_instructions & c_instructions).select { it.is_a?(RelativeInstruction) }
      #   raise "wtf" if r.size > 1
      #
      #   r = r.first
      #
      #   if r
      #     raise "yay!"
      #     delta = r.delta_for(b, c)
      #
      #     RelativeInstruction.create(location_space, from, delta, b)
      #   end
      # elsif b_coords
      #   a_instructions = location_space.instructions_for_label(a)
      #   c_instructions = location_space.instructions_for_label(c)
      #
      #   r = (a_instructions & c_instructions).select { it.is_a?(RelativeInstruction) }
      #   raise "wtf" if r.size > 1
      #
      #   r = r.first
      #
      #   if r
      #     raise "yay!"
      #     delta = r.delta_for(from, c)
      #
      #     RelativeInstruction.create(location_space, from, delta / 2, b)
      #   end
      # elsif c_coords
      #   b_instructions = location_space.instructions_for_label(b)
      #   a_instructions = location_space.instructions_for_label(a)
      #
      #   r = (b_instructions & a_instructions).select { it.is_a?(RelativeInstruction) }
      #   raise "wtf" if r.size > 1
      #
      #   r = r.first
      #
      #   if r
      #     debugger
      #     raise "yay!"
      #     delta = r.delta_for(from, b)
      #
      #     RelativeInstruction.create(location_space, b, delta, c)
      #   end
      # end
    end

    create_translated_between_instructions unless resolved?

    check_for_aliases unless resolved?
  end

  def create_translated_between_instructions
    $i ||= 0
    $i += 1

    debugger if $i > 5_000

    a, c = outer.to_a

    location_space.label_to_instructions[a].each do |a_instruction|
      next unless a_instruction.is_a?(RelativeInstruction)

      other_a = (a_instruction.labels.to_set - Set[a]).first
      vector_a = a_instruction.delta_for(a, other_a)

      next if vector_a.zero?

      location_space.label_to_instructions[c].each do |c_instruction|
        next unless c_instruction.is_a?(RelativeInstruction)

        other_c = (c_instruction.labels.to_set - Set[c]).first
        vector_c = c_instruction.delta_for(c, other_c)

        next if vector_c.zero?

        if vector_a == vector_c
          new_outer = Set[other_a, other_c]

          possible_matches = location_space.label_to_instructions[other_a]
          possible_matches = possible_matches.select { it.is_a?(BetweenInstruction) }

          new_center = nil

          possible_matches.each do |possible_match|
            if possible_match.outer == new_outer
              new_center = possible_match.center
            end
          end

          unless new_center
            new_center = LocationSpace.generate_label
            BetweenInstruction.create(location_space, new_center, new_outer)
          end

          RelativeInstruction.create(location_space, center, vector_a, new_center)
        end
      end
    end
  end

  def check_for_aliases
    my_labels = labels.to_set

    my_labels.to_a[1..].each do |lookup_label|
      location_space.label_to_instructions[lookup_label].each do |candidate|
        next unless candidate.is_a?(BetweenInstruction)

        candidate_labels = candidate.labels

        in_common = (candidate_labels.to_a & my_labels.to_a)

        if in_common.size == 2
          translate = ->(label) { in_common.include?(label) ? label : nil }

          if translate.call(center) == translate.call(candidate.center)
            if outer.map(&translate).to_set == candidate.outer.map(&translate).to_set
              from, to = [*my_labels, *candidate_labels] - in_common

              location_space.alias_found(from, to)
            end
          end
        end
      end
    end
  end

  def to_s(alias_map = nil)
    a, c = outer.sort

    if alias_map
      a = alias_map[a] || a
      c = alias_map[c] || c

      BetweenInstruction.new(nil, alias_map[center] || center, [a, c]).to_s
    else
      "#{center} is between #{a} and #{c}"
    end
  end
end
