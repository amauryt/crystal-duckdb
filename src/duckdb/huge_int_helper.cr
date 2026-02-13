module DuckDB
  module HugeIntHelper
    private FORMAT = IO::ByteFormat::BigEndian

    def self.huge_to_i128(value : LibDuckDB::HugeInt) : Int128
      aux_io = IO::Memory.new(16)
      aux_io.write_bytes(value.upper, FORMAT)
      aux_io.write_bytes(value.lower, FORMAT)
      aux_io.rewind
      Int128.from_io(aux_io, FORMAT)
    end

    def self.i128_to_huge(value : Int128) : LibDuckDB::HugeInt
      aux_io = IO::Memory.new(16)
      value.to_io(aux_io, FORMAT)
      aux_io.rewind
      result = LibDuckDB::HugeInt.new
      result.upper = Int64.from_io(aux_io, FORMAT)
      result.lower = UInt64.from_io(aux_io, FORMAT)
      result
    end

    def self.uhuge_to_u128(value : LibDuckDB::UnsignedHugeInt) : UInt128
      aux_io = IO::Memory.new(16)
      aux_io.write_bytes(value.upper, FORMAT)
      aux_io.write_bytes(value.lower, FORMAT)
      aux_io.rewind
      UInt128.from_io(aux_io, FORMAT)
    end

    def self.u128_to_uhuge(value : UInt128) : LibDuckDB::UnsignedHugeInt
      aux_io = IO::Memory.new(16)
      value.to_io(aux_io, FORMAT)
      aux_io.rewind
      result = LibDuckDB::UnsignedHugeInt.new
      result.upper = UInt64.from_io(aux_io, FORMAT)
      result.lower = UInt64.from_io(aux_io, FORMAT)
      result
    end

    def self.uuid_to_libvalue(value : UUID) : LibDuckDB::Value
      aux_io = IO::Memory.new(value.bytes.to_slice)
      result = LibDuckDB::UnsignedHugeInt.new
      result.upper = UInt64.from_io(aux_io, FORMAT)
      result.lower = UInt64.from_io(aux_io, FORMAT)
      LibDuckDB.create_uuid(result)
    end

    def self.uhuge_to_uuid(value : LibDuckDB::UnsignedHugeInt) : UUID
      aux_io = IO::Memory.new(16)
      aux_io.write_bytes(value.upper, FORMAT)
      aux_io.write_bytes(value.lower, FORMAT)
      aux_slice = aux_io.to_slice
      # Internally, DuckDB flips the initial bit of the initial byte for UUID
      # See https://github.com/duckdb/duckdb/issues/19513#issuecomment-3453949330
      aux_slice[0] = aux_slice[0] ^= 0x80
      UUID.new(aux_slice)
    end
  end
end