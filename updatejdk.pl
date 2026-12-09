#! perl

use strict;

use JSON;
use File::Slurp;

sub wget
{
  my ($url, $localfile)=@_;

  system("wget -nc -O downloads/$localfile $url");
}

sub file
{
  my $filename=$_[0];
  read_file("downloads/$filename");
}

foreach my $version (@ARGV)
{
  my $version_url="https://api.adoptium.net/v3/assets/latest/$version/hotspot?architecture=x64&image_type=jdk&os=windows&vendor=eclipse";
  my $json_file="releaseinfo_$version.json";

  unlink("downloads/$json_file");
  wget($version_url, $json_file);

  my $json=decode_json(file($json_file));
  my $package_name=$json->[0]->{release_name};

  if(-d $package_name) {
    print "$package_name already exists\n";
    next;
  }

  my $zipfile=$json->[0]->{binary}->{package}->{name};
  wget($json->[0]->{binary}->{package}->{link},$zipfile);
  
  my $sigfile="$zipfile.sig";
  wget($json->[0]->{binary}->{package}->{signature_link},$sigfile);

  my $valid=system("gpg --verify downloads/$sigfile") == 0;
  if(!$valid) {
    print "sig verification failed\n";
    next;
  }
  system("unzip downloads/$zipfile");
  open(FILE, ">", "\\Tools\\jdk$version.cmd");
  print FILE "set JAVA_HOME=C:\\Tools\\jdk\\$package_name
set PATH=%JAVA_HOME%\\bin;%PATH%
";
  close FILE;
}
