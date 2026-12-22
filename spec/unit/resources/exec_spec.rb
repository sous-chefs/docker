# frozen_string_literal: true

require 'spec_helper'
require 'docker'

describe 'docker_exec' do
  step_into :docker_exec
  platform 'ubuntu'

  recipe do
    docker_exec 'check' do
      container 'app'
      command ['check']
      returns [1, 2]
    end
  end

  before do
    app = Docker::Container.allocate
    allow(app).to receive(:exec).and_return(['', '', status])
    allow(Docker::Container).to receive(:get).and_return(app)
  end

  context 'with an unexpected status' do
    let(:status) { 3 }

    it 'reports all allowed exit codes and the actual exit code' do
      expect { chef_run }.to raise_error(/Expected process to exit with 1 or 2, but received 3/)
    end
  end

  context 'with an allowed nonzero status' do
    let(:status) { 2 }

    it 'accepts the configured return value' do
      expect { chef_run }.not_to raise_error
    end
  end
end
