# frozen_string_literal: true

property :dns_port, Integer, callbacks: { 'must be a port or zero' => proc { |v| (0..65_535).cover?(v) } }
property :cache_size, Integer, callbacks: { 'must be nonnegative' => proc { |v| v >= 0 } }
property :local_ttl, Integer, callbacks: { 'must be nonnegative' => proc { |v| v >= 0 } }
property :dns_forward_max, Integer, callbacks: { 'must be positive' => proc(&:positive?) }
