# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [0.3.0] - 2026-12-22

### Added

- Support for SQL datatype HUGEINT as Crystal INT128.
- Support for SQL datatype UHUGEINT as Crystal UINT128.
- Support for SQL datatype UUID as Crystal UUID.
- Support for SQL datatype BITSTRING as Crystal BitArray.
- Support to append a default value.
- Getter for DuckDB engine version.

### Changed

- Dropped support for DuckDB engine v1.x.
- Adopted data chunk C API to read result set data.
- Updated crystal-db to v0.15.0.

### Fixed

- Parsing of URI for an in memory database.
- Type of connection for unperepared statements in result sets.
