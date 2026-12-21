# frozen_string_literal: true

module DockerCookbook
  module DockerHelpers
    module Container
      def gpu_device_request(selection, driver)
        request = { 'Driver' => driver, 'Capabilities' => [['gpu']] }
        if selection == 'all'
          request['Count'] = -1
        else
          request['DeviceIDs'] = selection.delete_prefix('device=').split(',')
        end
        request
      end

      def gpu_selection(request)
        return 'all' if request['Count'] == -1
        return if Array(request['DeviceIDs']).empty?

        "device=#{request['DeviceIDs'].join(',')}"
      end

      def cgroupv2?
        return if node.dig('filesystem', 'by_device').nil?
        node.dig('filesystem', 'by_device').key?('cgroup2')
      end
    end
  end
end
