class DuckDB::UnpreparedStatement < DB::Statement
  def initialize(connection, command)
    super(connection, command)
  end

  protected def perform_query(args : Enumerable) : DB::ResultSet
    perform_query_or_exec(args)
  end

  protected def perform_exec(args : Enumerable) : DB::ExecResult
    result = perform_query_or_exec(args)
    rows_changed = result.rows_changed
    DB::ExecResult.new rows_changed, rows_changed
  end

  protected def duckdb_connection
    @connection.as(Connection).to_unsafe
  end

  private def perform_query_or_exec(args : Enumerable) : DB::ResultSet
    raise Exception.new("Unprepared statement exec/query with args is not supported") if args.size > 0
    ResultSet.new self
  end
end
