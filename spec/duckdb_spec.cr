require "./spec_helper"

describe DuckDB do
  it "should return shard version" do
    DuckDB::VERSION.should be_a(String)
  end

  it "should return the engine version" do
    DuckDB.engine_version.should be_a(String)
  end
end