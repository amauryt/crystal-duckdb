class DuckDB::ResultSet < DB::ResultSet
  @data_chunk_row_index = -1_i64
  @data_chunk_row_count = 0_u64
  @column_index = 0

  macro duckdb_vector_data_item(primitive_kind)
    vector_data.unsafe_as(Pointer({{primitive_kind}}))[@data_chunk_row_index]
  end

  def initialize(@statement : Statement)
    check LibDuckDB.execute_prepared(duckdb_statement, out @result)
    @data_chunk = LibDuckDB.fetch_chunk(@result)
  end

  def initialize(@statement : UnpreparedStatement)
    check LibDuckDB.query(@statement.connection.as(DuckDB::Connection), @statement.command, out @result)
    @data_chunk = LibDuckDB.fetch_chunk(@result)
  end

  protected def do_close
    LibDuckDB.destroy_data_chunk(pointerof(@data_chunk))
    LibDuckDB.destroy_result(self)
  end

  def move_next : Bool
    return false if @data_chunk.null? # First check is for initialization data chunk
    @data_chunk_row_count = LibDuckDB.data_chunk_get_size(@data_chunk) if @data_chunk_row_count.zero?
    @data_chunk_row_index += 1
    if @data_chunk_row_index >= @data_chunk_row_count
      LibDuckDB.destroy_data_chunk(pointerof(@data_chunk))
      @data_chunk = LibDuckDB.fetch_chunk(@result)
      return false if @data_chunk.null?
      @data_chunk_row_index = 0_i64
      @data_chunk_row_count = LibDuckDB.data_chunk_get_size(@data_chunk)
    end
    @column_index = 0
    return true
  end

  def read
    vector = LibDuckDB.data_chunk_get_vector(@data_chunk, @column_index)
    vector_validity = LibDuckDB.vector_get_validity(vector)

    if LibDuckDB.validity_row_is_valid(vector_validity, @data_chunk_row_index).zero?
      @column_index += 1
      return nil
    end

    vector_data = LibDuckDB.vector_get_data(vector)

    column_type = LibDuckDB.column_type(self, @column_index)

    value = case column_type
      when .invalid?
        raise Exception.new("Invalid column type at column index #{@column_index}")
      when .boolean?
        duckdb_vector_data_item(LibDuckDB::CBool) != 0_u8
      when .tinyint?
        duckdb_vector_data_item(Int8)
      when .smallint?
        duckdb_vector_data_item(Int16)
      when .integer?
        duckdb_vector_data_item(Int32)
      when .bigint?
        duckdb_vector_data_item(Int64)
      when .utinyint?
        duckdb_vector_data_item(UInt8)
      when .usmallint?
        duckdb_vector_data_item(UInt16)
      when .uinteger?
        duckdb_vector_data_item(UInt32)
      when .ubigint?
        duckdb_vector_data_item(UInt64)
      when .float?
        duckdb_vector_data_item(Float32)
      when .double?
        duckdb_vector_data_item(Float64)
      when .varchar?
        varchar = duckdb_vector_data_item(LibDuckDB::Varchar)
        size = varchar.inlined.length # same as varchar.pointer.length
        string_ptr = LibDuckDB.string_is_inlined(varchar) == 0 ? varchar.pointer.ptr : varchar.inlined.inlined.to_unsafe
        String.new(string_ptr, size)
      when .blob?
        blob = duckdb_vector_data_item(LibDuckDB::Varchar) # The internal type of Blobs is LibDuckDB::Varchar
        size = blob.inlined.length # same as blob.pointer.length
        data_ptr = LibDuckDB.string_is_inlined(blob) == 0 ? blob.pointer.ptr : blob.inlined.inlined.to_unsafe
        bytes = Bytes.new(size)
        bytes.copy_from(data_ptr, size)
        bytes
      when .timestamp?
        Timestamp.new duckdb_vector_data_item(LibDuckDB::Timestamp).micros
      when .date?
        Date.new duckdb_vector_data_item(LibDuckDB::Date).days
      when .time?
        TimeOfDay.new duckdb_vector_data_item(LibDuckDB::Time).micros
      when .interval?
        interval = duckdb_vector_data_item(LibDuckDB::Interval)
        Interval.new interval.micros, interval.days, interval.months
      when .hugeint?
        HugeIntHelper.huge_to_i128(duckdb_vector_data_item(LibDuckDB::HugeInt))
      when .uhugeint?
        HugeIntHelper.uhuge_to_u128(duckdb_vector_data_item(LibDuckDB::UnsignedHugeInt))
      when .uuid?
        HugeIntHelper.uhuge_to_uuid(duckdb_vector_data_item(LibDuckDB::UnsignedHugeInt))
      when .bit?
        BitStringHelper.varchar_to_bitarray(duckdb_vector_data_item(LibDuckDB::Varchar))
      else
        raise Exception.new("Reading DuckDB type #{column_type} is not supported.")
      end
    @column_index += 1
    value
  end

  def read(t : Time.class) : Time
    read(Timestamp).to_time
  end

  def read(t : Time?.class) : Time?
    read(Timestamp?).try &.to_time
  end

  def column_count : Int32
    LibDuckDB.column_count(self).to_i32
  end

  def column_name(index : Int32) : String
    p = LibDuckDB.column_name(self, index)
    p.null? ? "" : String.new(p)
  end

  def next_column_index : Int32
    @column_index <= column_count ? @column_index : column_count
  end

  protected def rows_changed
    LibDuckDB.rows_changed(self).to_i64
  end

  protected def duckdb_statement
    @statement.as(Statement)
  end

  def to_unsafe
    pointerof(@result)
  end

  private def check(state : LibDuckDB::State)
    unless state.success?
      message_p = LibDuckDB.result_error(pointerof(@result))

      message = if message_p.null?
                  "Error with command `#{@statement.command}`"
                else
                  String.new(message_p)
                end
      raise Exception.new(message)
    end
  end
end
