module DuckDB
  module BitStringHelper
    def self.varchar_to_bitarray(bit_string : LibDuckDB::Varchar) : BitArray
      # the length in the struct is the padding byte plus the bytesize of the bit string
      bytesize = bit_string.inlined.length - 1 # same as `varchar.pointer.length - 1`
      bit_string_ptr = LibDuckDB.string_is_inlined(bit_string) == 0 ? bit_string.pointer.ptr : bit_string.inlined.inlined.to_unsafe
      # first byte indicates the number of padding bits
      padding = bit_string_ptr[0]
      bitsize = bytesize * 8 - padding
      data_ptr = bit_string_ptr + 1
      BitArray.new(bitsize) do |i|
        # offset = i + padding
        byte_index, bit_index = (i + padding).divmod(8)
        data_ptr[byte_index] & (1 << (7 - bit_index)) != 0
      end
    end

    def self.bitarray_to_libvalue(bit_array : BitArray) : LibDuckDB::Value
      bitsize = bit_array.size
      bytesize = ((bitsize - 1) // 8) + 1 # only for data bytes
      bytesize += 1 # data bytes plus 1 padding byte
      bytes = Bytes.new(bytesize)
      padding = (8 - (bitsize % 8)).to_u8
      padding = 0_u8 if padding == 8_u8
      padding_bits = 255_u8 >> (8_u8 - padding)
      bytes[0] = padding
      bytes[1] = padding_bits
      bit_array.each_with_index(offset: padding) do |bit, i|
        byte_index = (i // 8) + 1
        bytes[byte_index] <<= 1
        bytes[byte_index] |= 1 if bit
      end
      LibDuckDB.create_bit LibDuckDB::Bit.new(data: bytes.to_unsafe, size: bytesize)
    end
  end
end