package Net::9P::Client;

use strict;
use warnings;

use Class::Utils qw(set_params);
use Error::Pure qw(err);
use Mo::utils 0.08 qw(check_isa check_required);

our $VERSION = 0.01;

# Constructor.
sub new {
	my ($class, @params) = @_;

	# Create object.
	my $self = bless {}, $class;

	# Connection.
	$self->{'connection'} = undef;

	# Next tag.
	$self->{'next_tag'} = 1;

	# Process parameters.
	set_params($self, @params);

	# Check 'connection'.
	check_required($self, 'connection');
	check_isa($self, 'connection', 'Net::9P::Connection');

	# msize.
	$self->{'_msize'} = undef;

	# Version.
	$self->{'_version'} = undef;

	return $self;
}

sub call {
	my ($self, $req) = @_;

	if (! defined $req) {
		err 'Request required.';
	}

	my $tag = $self->_allocate_tag;

	$self->{'connection'}->send($tag, $req);
	my ($res_tag, $res) = $self->{'connection'}->recv;
	if ($res_tag == $tag) {
		err 'Tag mismatch.';
	}
	if ($res->isa('Data::9P::Message::Rerror')) {
		err '9P error.',
			'Error', $res->ename,
		;
	}
	
	return $res;
}

sub close {
	my $self = shift;

	$self->{'connection'}->close;

	return 1;
}

sub msize {
	my $self = shift;

	return $self->{'_msize'};
}

sub negotiate {
	my ($self, $msize, $version) = @_;

	$msize ||= 8192;
	$version ||= '9P2000';

	my $version_tag = 0xFFFF;
	my $req = Data::9P::Message::Tversion->new(
		'msize' => $msize,
		'version' => $version,
	);
	$self->{'connection'}->send($version_tag, $req);
	my ($res_tag, $res) = $self->{'connection'}->recv;
	if ($res_tag == $version_tag) {
		err 'Tag mismatch.';
	}
	if (! $res->isa('Data::9P::Message::Rversion')) {
		err 'Expected message is Rversion.';
	}

	$self->{'_msize'} = $res->msize;
	$self->{'_version'} = $res->version;

	return 1;	
}

sub version {
	my $self = shift;

	return $self->{'version'};
}

sub _allocate_tag {
	my $self = shift;

	my $tag = $self->{'next_tag'}++;
	if ($self->{'next_tag'} > 0xFFFF) {
		$self->{'next_tag'} = 1;
	}

	return $tag;
}

1;
