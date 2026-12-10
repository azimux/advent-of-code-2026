#!/usr/bin/env ruby

# 17157,12504 is wrong!

# require "pry"
# require "pry-byebug"

class Array
  def pairs
    0.upto(size - 2) do |i|
      (i + 1).upto(size - 1) do |j|
        yield self[i], self[j]
      end
    end
  end
end

class InstructionResolver
  # wtf... there are duplicate locations hmmm...
  attr_accessor :label_to_location,
                :target_to_instructions,
                :label_to_instructions,
                :all_instructions,
                :unconsidered_instructions,
                :label_to_unconsidered_instructions

  attr_reader :added_since_undirty

  def initialize(instructions_text)
    undirty!
    $resolver = self

    self.target_to_instructions = {}
    self.label_to_instructions = {}
    self.label_to_unconsidered_instructions = {}
    self.label_to_location = {}
    self.all_instructions = Set.new
    self.unconsidered_instructions = Set.new

    instructions_text.split("\n").each do |instruction_text|
      instruction = Instruction.new(instruction_text)

      if instruction.is_a?(ExactLocationInstruction)
        label_to_location[instruction.target] = [instruction.x, instruction.y]
      else
        unconsidered_instructions << instruction
      end
    end

    dirty!
  end

  def resolve_until(label)
    return if location_of(label, resolve: false)

    last_resolved_instruction_count = nil
    last_instruction_count = nil

    unconsidered_instructions.each do |instruction|
      if instruction.all_labels.include?(label)
        add_instruction(instruction)
      end

      # binding.pry

      puts "add_unconsidered_instructions"
      add_unconsidered_instructions
    end

    while dirty? && !location_of(label, resolve: false)
      new_instruction_count = instruction_count
      new_resolved_instruction_count = resolved_instruction_count

      puts "#{label_to_location.size} locations found"
      puts "#{new_resolved_instruction_count} / #{new_instruction_count} resolved"

      if last_instruction_count == new_instruction_count &&
         last_resolved_instruction_count == new_resolved_instruction_count
        binding.pry
        $stop = true
      end

      last_resolved_instruction_count = new_resolved_instruction_count
      last_instruction_count = new_instruction_count

      undirty!

      $i ||= 0
      $i += 1
      puts "looping #{$i} times"

      puts "add_computed_relative_instructions"
      add_computed_relative_instructions
      puts "add_relative_positions_from_between_positions"
      add_relative_positions_from_between_positions

      puts "resolve_everything"
      resolve_everything

      # informational, not currently hitting
      # puts "resolve_overlapping_between_instructions"
      # resolve_overlapping_between_instructions

      if any_hidden_between_instructions?
        raise "there's hidden between instructions!!!"
      end

      puts "create_relative_instructions_for_all_resolved_points"
      create_relative_instructions_for_all_resolved_points

      if !dirty? && !location_of(label, resolve: false)
        binding.pry
        puts "add_unconsidered_instructions"
        add_unconsidered_instructions
      end
    end
  end

  def location_of(label, resolve: true)
    unless label_to_location.key?(label)
      resolve_until(label) if resolve
      target_to_instructions[label]&.each { resolve(it) }
    end

    label_to_location[label]
  end

  def resolve_everything
    unresolvable = all_instructions

    loop do
      new_unresolvable = []

      unresolvable.each do |instruction|
        if instruction.resolvable?(label_to_location)
          resolve(instruction)
        else
          new_unresolvable << instruction
        end
      end

      break if unresolvable.size == new_unresolvable.size

      unresolvable = new_unresolvable
    end
  end

  def instruction_count = all_instructions.size

  def resolved_instruction_count
    all_instructions.count do |instruction|
      instruction.all_labels.all? do |label|
        label_to_location.key?(label)
      end
    end
  end

  def each_location
    label_to_location.each_pair do |label, (x, y)|
      yield label, x, y
    end
  end

  # TODO: only do this when adding a new instruction!!!!
  def add_computed_relative_instructions
    relative_instructions = all_instructions.select { it.is_a?(RelativeLocationInstruction) }

    from_to_instruction = relative_instructions.group_by(&:from)

    relative_instructions.each do |instruction2|
      if from_to_instruction.key?(instruction2.target)
        # instruction2 goes from A (from) to B (target2)
        # instruction1 goes from B (from) to C (target1)
        from_to_instruction[instruction2.target].each do |instruction1|
          next if instruction1.target == instruction2.from

          dx = instruction2.dx + instruction1.dx
          dy = instruction2.dy + instruction1.dy

          if dx.zero? && dy.zero?
            apply_alias(instruction1.target, instruction2.from)
          else
            add_instruction(
              RelativeLocationInstruction.new(
                instruction1.target, dx, dy, instruction2.from
              )
            )
          end
        end
      end
    end
  end

  def add_instruction(instruction, add_inferred: false)
    if instruction.pointless?
      raise "Wtf #{instruction} is pointless!!"
    end

    return if all_instructions.include?(instruction)

    unconsidered_instructions.delete(instruction)
    all_instructions << instruction

    changed = false

    instructions = target_to_instructions[instruction.target] ||= []

    unless instructions.include?(instruction)
      changed = true
      instructions << instruction
    end

    instruction.each_label do |label|
      instructions = label_to_instructions[label] ||= []

      unless instructions.include?(instruction)
        changed = true
        instructions << instruction
      end
    end

    if changed
      dirty!

      increase_added_since_undirty!

      labels = instruction.all_labels

      labels.pairs do |label1, label2|
        instructions_to_consider = [
          *label_to_instructions[label1],
          *label_to_instructions[label2]
        ].uniq

        instructions_to_consider.pairs do |instruction1, instruction2|
          instruction1.aliases(instruction2).each do |(label1, label2)|
            apply_alias(label1, label2)
          end
        end
      end

      reindex!

      if add_inferred
        instruction.inferred_instructions.each do |inferred_instruction|
          add_instruction(inferred_instruction)
        end
      end
    end
  end

  def reindex!
    new_target_to_instructions = {}
    new_label_to_instructions = {}
    new_label_to_unconsidered_instructions = {}
    new_all_instructions = Set.new
    new_unconsidered_instructions = Set.new

    all_instructions.uniq.each do |instruction|
      next if instruction.pointless?

      new_all_instructions << instruction

      target = instruction.target
      instructions = new_target_to_instructions[target] ||= []
      instructions << instruction

      instruction.each_label do |label|
        instructions = new_label_to_instructions[label] ||= []
        instructions << instruction
      end
    end

    unconsidered_instructions.uniq.each do |instruction|
      next if instruction.pointless?

      new_unconsidered_instructions << instruction

      instruction.each_label do |label|
        instructions = new_label_to_unconsidered_instructions[label] ||= []
        instructions << instruction
      end
    end

    self.target_to_instructions = new_target_to_instructions
    self.label_to_instructions = new_label_to_instructions
    self.all_instructions = new_all_instructions
    self.unconsidered_instructions = new_unconsidered_instructions
    self.label_to_unconsidered_instructions = new_label_to_unconsidered_instructions
  end

  def apply_alias(*labels)
    dirty!

    from, to = labels.sort

    old_coords = label_to_location.delete(from)

    if old_coords
      if label_to_location[to] && label_to_location[to] != old_coords
        raise "Wtf mismatch for #{from} -> #{to}"
      end

      label_to_location[to] = old_coords
    end

    needs_reindex = false

    instructions_to_change = label_to_instructions[from]
    unless instructions_to_change.empty?
      needs_reindex = true
      instructions_to_change.each { it.apply_alias(from, to) }
    end

    instructions_to_change = label_to_unconsidered_instructions[from]
    if instructions_to_change&.any?
      needs_reindex = true
      instructions_to_change.each { it.apply_alias(from, to) }
    end

    reindex! if needs_reindex
  end

  def increase_added_since_undirty! = @added_since_undirty += 1

  def dirty!
    binding.pry if $stop
    @dirty ||= true
  end

  def dirty? = @dirty

  def undirty!
    @dirty = false
    @added_since_undirty = 0
  end

  def resolve(instruction)
    target = instruction.target

    return if label_to_location.key?(target)

    if instruction.resolvable?(label_to_location)
      label_to_location[target] = instruction.coordinates(label_to_location)
      dirty!
    end

    nil
  end

  def any_hidden_between_instructions?
    relative_instructions = all_instructions.select { it.is_a?(RelativeLocationInstruction) }

    relative_instructions.group_by(&:target).values.select do |v|
      v.size > 1
    end.any? do |instructions|
      instructions.any? do |instruction|
        dx = -instruction.dx
        dy = -instruction.dy

        instructions.any? { it.dx == dx && it.dy == dy }
      end
    end
  end

  def create_relative_instructions_for_all_resolved_points
    instruction_to_add = nil

    label_to_location.each_pair do |label1, (x1, y1)|
      label_to_location.each_pair do |label2, (x2, y2)|
        next if label1 == label2

        dx = x2 - x1
        dy = y2 - y1

        next if dx.zero? && dy.zero?

        instruction_to_add = RelativeLocationInstruction.new(label2, dx, dy, label1)

        if all_instructions.include?(instruction_to_add)
          instruction_to_add = nil
        else
          break
        end
      end

      break if instruction_to_add
    end

    add_instruction(instruction_to_add)
  end

  def add_unconsidered_instructions
    return if unconsidered_instructions.empty?

    to_add = unconsidered_instructions.select do |unconsidered_instruction|
      unconsidered_instruction.all_labels.any? do |label|
        label_to_location.key?(label)
      end
    end

    if to_add.empty?
      to_add = unconsidered_instructions.select do |unconsidered_instruction|
        unconsidered_instruction.all_labels.any? do |label|
          label_to_instructions.key?(label)
        end
      end
    end

    if to_add.empty?
      binding.pry
      # Do we want to throttle this maybe??
      to_add = unconsidered_instructions
    end

    to_add.each { add_instruction(it, add_inferred: true) }
  end

  def resolve_overlapping_between_instructions
    between_instructions = all_instructions.select { it.is_a?(BetweenLocationsInstruction) }

    between_instructions.each do |instruction1|
      between_instructions.each do |instruction2|
        next if instruction1 == instruction2

        points1 = [instruction1.target, instruction1.point1, instruction1.point2]
        points2 = [instruction2.target, instruction2.point1, instruction2.point2]

        if (points1 & points2).size == 3
          resolved, unresolved = [*points1, *points2].partition { label_to_location.key?(it) }
          next if resolved.empty?
          next if unresolved.empty?

          binding.pry
        end
      end
    end
  end

  def add_relative_positions_from_between_positions
    between_instructions = all_instructions.select { it.is_a?(BetweenLocationsInstruction) }
    relative_instructions = all_instructions.select { it.is_a?(RelativeLocationInstruction) }

    between_instructions.each do |instruction|
      points = [instruction.target, instruction.point1, instruction.point2]

      relative_instructions.each do |relative_instruction|
        if points.include?(relative_instruction.target) && points.include?(relative_instruction.from)
          raise "there's relative instructions to add!!"
        end
      end
    end
  end
end

class Instruction
  attr_accessor :target

  class << self
    def new(*args)
      return super if self != Instruction

      instruction_text = args.first

      int = /([-+]?\d+)/
      label = /([A-Z]+)/

      case instruction_text
      when /\A#{label} is at #{int},#{int}\z/ then ExactLocationInstruction
      when /\A#{label} is #{int},#{int} from #{label}\z/ then RelativeLocationInstruction
      when /\A#{label} is between #{label} and #{label}\z/ then BetweenLocationsInstruction
      else raise "not sure how to parse #{instruction_text}"
      end.new(*$~[1..])
    end
  end

  def initialize(target) = self.target = target.to_sym
  def resolvable?(...) = unresolved_labels(...).empty?
  def pointless? = false
  def inferred_instructions = []

  def aliases(other)
    return [] unless other.class == self.class

    alias_variables = potential_alias_variables.select do |potential_alias_variable|
      instance_variables.all? do |varname|
        if varname == potential_alias_variable
          instance_variable_get(varname) != other.instance_variable_get(varname)
        else
          instance_variable_get(varname) == other.instance_variable_get(varname)
        end
      end
    end

    alias_variables.map do |varname|
      [instance_variable_get(varname), other.instance_variable_get(varname)]
    end
  end

  def each_label(&) = all_labels.each(&)
  def potential_alias_variables = [:@target]
  def ==(other) = self.class == other.class && target == other.target
  def eql?(...) = self.==(...)

  def apply_alias(from, to)
    self.target = to if target == from
  end

  def label_to_s(label)
    coords = $resolver.location_of(label, resolve: false)
    coords = coords ? coords.inspect : ""
    "#{label}#{coords}"
  end
end

class ExactLocationInstruction < Instruction
  attr_accessor :x, :y

  def initialize(target, x, y)
    super(target)

    self.x = x.to_i
    self.y = y.to_i
  end

  def unresolved_labels(...) = raise "wtf"
  def coordinates(...) = raise "wtf"
  def aliases(...) = raise "wtf"
  def apply_alias(...) = raise "wtf"
end

class RelativeLocationInstruction < Instruction
  attr_accessor :dx, :dy, :from

  def initialize(target, dx, dy, from)
    target = target.to_sym
    from = from.to_sym
    dx = dx.to_i
    dy = dy.to_i

    super(target)

    self.from = from
    self.dx = dx
    self.dy = dy

    if target.to_s < from.to_s
      self.target = from
      self.from = target
      self.dx = -dx
      self.dy = -dy
    end
  end

  def aliases(other)
    result = []

    return result unless other.class == self.class
    return result if pointless? || other.pointless?

    if dx == other.dx && dy == other.dy
      result << [from, other.from] if target == other.target
      result << [target, other.target] if from == other.from
    elsif -dx == other.dx && -dy == other.dy
      result << [from, other.target] if target == other.from
      result << [target, other.from] if from == other.target
    end

    result
  end

  def unresolved_labels(label_to_location)
    label_to_location.key?(from) ? [] : [from]
  end

  def all_labels = [target, from]

  def coordinates(label_to_location)
    x, y = label_to_location[from]

    [x + dx, y + dy]
  end

  def apply_alias(from, to)
    super
    self.from = to if self.from == from
  end

  def pointless? = from == target

  def potential_alias_variables = [*super, :@from]
  def ==(other) = super && other.from == from && other.dx == dx && other.dy == dy
  def hash = [target, dx, dy, from].hash

  def to_s = inspect
  def inspect = "#{label_to_s(target)} is #{dx},#{dy} from #{label_to_s(from)}"
end

class BetweenLocationsInstruction < Instruction
  attr_accessor :point1, :point2

  def initialize(target, point1, point2)
    point1, point2 = [point1, point2].sort

    super(target)

    self.point1 = point1.to_sym
    self.point2 = point2.to_sym
  end

  def unresolved_labels(label_to_location)
    [point1, point2].reject { label_to_location.key?(it) }
  end

  def all_labels = [target, point1, point2]

  def coordinates(label_to_location)
    x1, y1 = label_to_location[point1]
    x2, y2 = label_to_location[point2]

    [(x1 + x2) / 2, (y1 + y2) / 2]
  end

  def inferred_instructions
    # 1 T 2
    [
      LeapFrogInstruction.new(point2, point1, target),
      LeapFrogInstruction.new(point1, point2, target)
    ]
  end

  def potential_alias_variables
    [
      *super,
      :@point1,
      :@point2
    ]
  end

  def apply_alias(from, to)
    super

    self.point1 = to if point1 == from
    self.point2 = to if point2 == from

    self.point1, self.point2 = [point1, point2].sort
  end

  def ==(other) = super && other.point1 == point1 && other.point2 == point2
  def hash = [target, point1, point2].hash

  def to_s = inspect
  def inspect = "#{label_to_s(target)} is between #{label_to_s(point1)} and #{label_to_s(point2)}"
end

class LeapFrogInstruction < Instruction
  attr_accessor :jump_from, :jump_over

  def initialize(target, jump_from, jump_over)
    super(target)

    self.jump_from = jump_from.to_sym
    self.jump_over = jump_over.to_sym
  end

  def unresolved_labels(label_to_location)
    [jump_from, jump_over].reject { label_to_location.key?(it) }
  end

  def all_labels = [target, jump_from, jump_over]

  def coordinates(label_to_location)
    # T = JF + 2(JO - JF)
    # T = JF + 2JO - 2JF
    # T = -JF + 2JO

    jump_from_x, jump_from_y = label_to_location[jump_from]
    jump_over_x, jump_over_y = label_to_location[jump_over]

    [-jump_from_x + (2 * jump_over_x), -jump_from_y + (2 * jump_over_y)]
  end

  def potential_alias_variables
    [
      *super,
      :@jump_over,
      :@jump_from
    ]
  end

  def apply_alias(from, to)
    super

    self.jump_over = to if jump_over == from
    self.jump_from = to if jump_from == from
  end

  def ==(other) = super && other.jump_over == jump_over && other.jump_from == jump_from
  def hash = [target, jump_over, jump_from].hash

  def to_s = inspect

  def inspect
    "#{label_to_s(target)} is reachable if you hop over #{label_to_s(jump_over)} from #{label_to_s(jump_from)}"
  end
end

input_filename = "input.txt"
# input_filename = "test_input3.txt"
# input_filename = "test_input4.txt"
input_data = File.read(input_filename).strip

resolver = InstructionResolver.new(input_data)

puts
puts "SHOVEL: #{resolver.location_of(:SHOVEL).join(",").inspect}"
puts "X: #{resolver.location_of(:X)&.join(",").inspect}"
