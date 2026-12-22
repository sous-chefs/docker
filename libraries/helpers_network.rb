# frozen_string_literal: true

module DockerCookbook
  module DockerHelpers
    module Network
      def ip_address_from_container_networks(container, mode = nil)
        networks = container.info.dig('NetworkSettings', 'Networks')
        return unless networks

        endpoint = mode ? networks[mode] : networks.values.first
        endpoint&.dig('IPAMConfig', 'IPv4Address')
      end

      def normalize_container_network_mode(mode)
        return 'bridge' if mode == 'default'
        return mode unless mode.is_a?(String) && mode.start_with?('container:')

        # Extract container name/id from network mode
        container_ref = mode.split(':', 2)[1]
        begin
          # Try to get the container by name or ID
          container = Docker::Container.get(container_ref, {}, connection)
          # Return normalized form with full container ID
          "container:#{container.id}"
        rescue Docker::Error::NotFoundError, Docker::Error::TimeoutError
          # If container not found, return original value
          mode
        end
      end
    end
  end
end
