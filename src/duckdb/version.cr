module DuckDB
  VERSION = {{ `shards version "#{__DIR__}"`.chomp.stringify }}

  # Returns the version of the linked DuckDB, with a version postfix for dev versions.
  def self.engine_version : String
    String.new(LibDuckDB.library_version)
  end
end
