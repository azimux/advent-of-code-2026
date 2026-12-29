class SolutionsRactor < Ractor
  class << self
    def new(filename)
      filename = filename.gsub(/.txt\z/, ".dump")

      super do |filename|
        loop do
          case receive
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

  def write_values(filename, values)
    File.open(filename, "a") do |f|
      Marshal.dump(values, f)
    end
  end
end
