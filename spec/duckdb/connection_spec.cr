require "../spec_helper"

describe DuckDB::Connection do
  it "reports the driver name" do
    with_cnn do |cnn|
      cnn.driver_name.should eq("duckdb")
    end
  end

  it "reports the server name" do
    with_cnn do |cnn|
      cnn.server_name.should eq("DuckDB")
    end
  end

  it "reports the linked library version as the server version" do
    with_cnn do |cnn|
      cnn.server_version.should eq(cnn.scalar("select version()"))
    end
  end
end
