class SolutionsRactor < Ractor
  class << self
    def new(filename)
      filename = filename.gsub(/.txt\z/, ".dump")

      super do |filename|
        loop do
          case receive
          in Integer => x, Integer => y, Symbol => value
            write_values(filename, [x, y] => value)
          in Hash => values
            write_values(filename, values)
          in :get_values, port
            values = {}

            if File.exist?(filename)
              File.open(filename, "r") do |f|
                values.merge!(Marshal.load(f)) until f.eof?
              end

              write_values(filename, values)
            end

            port.send(values, move: true)
          end
        end
      end
    end
  end

  def solution_found(x, y, value) = send([x, y, value].freeze)

  private

  def write_values(filename, values)
    File.open(filename, "a") do |f|
      Marshal.dump(values, f)
    end
  end
end
