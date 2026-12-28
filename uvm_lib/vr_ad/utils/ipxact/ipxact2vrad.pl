eval 'exec perl -S $0 ${1+"$@"}'
if 0;
# -*- mode: cperl -*-

use strict;
use warnings;
use Getopt::Long;
use XML::LibXML;
use File::Basename;


my $VERSION="1.0";
my $SCRIPTNAME = basename($0);
my $logfile=$SCRIPTNAME;

my %vr_ad_access_kinds = (
  'RW'    => 'Read Write'
 ,'R'     => 'Read Only'
 ,'W'     => 'Write Only'
 ,'RW1C'  => 'Read, Write 1 Clears the the field'
 ,'RC'    => 'Read Clear'
 ,'RW1S'  => 'Read Write 1 Set, does not clear bits on 0'
 ,'W1T'   => 'Write toggle'
 ,'RWo'   => 'Write once, read as is usual'
 ,'Wo'    => 'Write once, no read'
 ,'UM'    => 'User defined mask, set by the [set|get]_[r|w]mask methods'
 ,'OFF'   => 'No read and no write'

);


my $vradFieldType  = join('', 'uint (bits : ');
my $vradFieldWidth  = 4;
my $vradFieldEnum = '';
my $vradFieldEnumVals = '';
my @allEnums;
my @emptyEnums;

my ($xmlfile, $vradfile, $u_prefix, $a_prefix, $keepcase, $debug, $regfilterpattern, $accessfile, $notest);
GetOptions (
  'i=s'            => \$xmlfile,
  'o=s'            => \$vradfile,
  'user_prefix=s'  => \$u_prefix,
  'keep_case'      => \$keepcase,
  'regfilter=s'    => \$regfilterpattern,
  'afile=s'        => \$accessfile,
  'no_test'        => \$notest,
  'auto_prefix'    => \$a_prefix,
  'debug'          => \$debug,
  'help'           => \&syntax
);
&syntax() if $Getopt::Long::error;


$logfile=~s/.pl$/.log/;
open(LOG,">", $logfile) or die "Cannot create log file '$logfile'.\n";
&log("$SCRIPTNAME version $VERSION\n\n");



## Argument defaults:
$vradfile = 'generate_regs.e' unless defined $vradfile;
$debug = 0 unless defined $debug;
$u_prefix = join('', $u_prefix, '_') if defined $u_prefix;
$u_prefix = '' unless defined $u_prefix;
$keepcase = 0 unless defined $keepcase;


&log("INFO: registers will be filtered out of the vr_ad file if their names match the regexp /$regfilterpattern/.\n") if defined $regfilterpattern;
$regfilterpattern = '^\s*$' unless defined $regfilterpattern; # match only empty strings by default



my %access_overrides;
my $access_override_count=0;
if (defined $accessfile) {
  &read_access_file( $accessfile );
}

## Parse XML file:
die "Please specify an XML file name\n" unless defined $xmlfile;
die "XML file '$xmlfile' does not exist\n" unless -r $xmlfile;
my $parser = XML::LibXML->new();
my $ipxml = $parser->parse_file($xmlfile);
&log("File $xmlfile is parsed successfully\n");

$vradfile =~ s/.(xml|spirit|ipxact)$/_regs.e/i;
open(VRAD, '>', $vradfile) or die "Cannot created vr_ad e file  '$vradfile'\n";
print VRAD "// Automatically generated from $xmlfile\n//DO NOT EDIT, or your changes may be lost\n<'\n\n";
print VRAD "import vr_ad/e/vr_ad_top;\n\n";


## Some statistics counters
my ($numregs, $numfiles, $nummaps, $numrsvdfld) = (0,0,0,0);
my @allmaps;



my $skipregcount = 0;
foreach my $component ($ipxml->getElementsByTagName('spirit:component')) {
  my $cname = ($component->getElementsByTagName('spirit:name'))[0]->getFirstChild->getData();
  &log("component name = $cname\n") if $debug;
  print VRAD "// Component = $cname\n";
  #$hlist->add($cname, '-itemtype' => 'text', '-text' => $cname) if $gui;

  MAPS : foreach my $memoryMap ($component->getElementsByTagName('spirit:memoryMap')) {
    $nummaps++;
    my $mapname = ($memoryMap->getElementsByTagName('spirit:name'))[0]->getFirstChild->getData();
    my $path = "$cname/$mapname";

    my $vradMapKind = $keepcase ? $mapname : uc($mapname);
    $vradMapKind =~ s/:/__/g;
    $vradMapKind =~ s/-/__/g;
    $vradMapKind =~ s/\./__/g;


    $vradMapKind = join('', $u_prefix, $vradMapKind );
    push @allmaps, $vradMapKind;
    &log("memoryMap = $path\n") if $debug;
    print VRAD "// memoryMap = $mapname\n";
    print VRAD "extend vr_ad_map_kind : [$vradMapKind];\n\n";
    #$hlist->add($path, '-itemtype' => 'text', '-text' => $mapname) if $gui;

    my @files;
    FILES : foreach my $addressBlock ($memoryMap->getElementsByTagName('spirit:addressBlock')) {
      $numfiles++;
      my $adrname = ($addressBlock->getElementsByTagName('spirit:name'))[0]->getFirstChild->getData();
      my $vradRegFileOffset = ($addressBlock->getElementsByTagName('spirit:baseAddress'))[0]->getFirstChild->getData();
      my $vradRegFileSize   = ($addressBlock->getElementsByTagName('spirit:range'))[0]->getFirstChild->getData();
      my $vradBitWidth      = ($addressBlock->getElementsByTagName('spirit:width'))[0]->getFirstChild->getData();

      my $vradHdlPath       = ($addressBlock->getElementsByTagName('vendorExtensions:hdl_path'));

     if (length $vradHdlPath != 0) {
	$vradHdlPath       = ($addressBlock->getElementsByTagName('vendorExtensions:hdl_path'))[0]->getFirstChild->getData();
      } else {
	$vradHdlPath       = ($addressBlock->getChildrenByTagName('vendorExtensions:hdl_path'));
      }

      my $vradEndian        = $addressBlock->getElementsByTagName('vendorExtensions:endianess');

      if ($vradEndian =~ /little/) {
	$vradEndian = 'packing.low';
	} else {
	  $vradEndian = 'packing.high';
	}


      $vradBitWidth = hex($vradBitWidth) if ($vradBitWidth =~ /0x/);
      my $vradByteWidth     = $vradBitWidth / 8;
      $path = "$cname/$mapname/$adrname";
      my $vradRegFileKind = $keepcase ? $adrname : uc($adrname);
      ##$vradRegFileKind = join( '', $vradMapKind, $vradRegFileKind) if defined $a_prefix;
      $vradRegFileKind = join( '', $u_prefix, $vradRegFileKind);



      push @files, { 'name' => $adrname, 'kind' => $vradRegFileKind, 'offset' => $vradRegFileOffset, 'size' => $vradRegFileSize };

      &log("addressBlock = $path\n") if $debug;
      print VRAD "// Register file = $vradRegFileKind\n";
      print VRAD "extend vr_ad_reg_file_kind : [$vradRegFileKind];\n\n";
      print VRAD "extend $vradRegFileKind vr_ad_reg_file {\n  keep size == $vradRegFileSize;\n  keep addressing_width_in_bytes == $vradByteWidth;\n";


      

      print VRAD "  keep packing_mode == $vradEndian;\n";
      print VRAD "};\n\n";


      REGS : foreach my $register ($addressBlock->getElementsByTagName('spirit:register')) {
        $numregs++;
        my $regname = ($register->getElementsByTagName('spirit:name'))[0]->getFirstChild->getData();
        my $regpath = "$cname/$mapname/$adrname/$regname";

        if ($regname =~ $regfilterpattern) {
          &log("Skipping register $regname due to use of -regfilter switch\n") if ($debug or ($skipregcount < 10));
          &log("Skipped more than 10 registers because of -regfilter switch, will not report further occurences\n") if ($skipregcount == 11);
          $skipregcount++;
          next REGS;
        }

        my $vradRegKind = $keepcase ? $regname : uc($regname);
	$vradRegKind = join( '', $vradRegFileKind, '_', $vradRegKind) if defined $a_prefix;


        $vradRegKind =~ s/:/__/g;
        $vradRegKind =~ s/-/__/g;
        $vradRegKind =~ s/\./__/g;
        $vradRegKind =~ s/___/__/g;
        $vradRegKind =~ s/___/__/g;
        $vradRegKind =~ s/___/__/g;

        my $vradRegOffset = ($register->getElementsByTagName('spirit:addressOffset'))[0]->getFirstChild->getData();

	my $vradRegDescF = ($register->getChildrenByTagName('spirit:description'));

	my $vradRegAccess = 'RW';
        my $aa = $register->getChildrenByTagName('spirit:access');



	if (length $aa != 0) {
	  $vradRegAccess = &vradAccessType( ($register->getElementsByTagName('spirit:access'))[0]->getFirstChild->getData() );
	} else {
	  $aa = $register->getChildrenByTagName('vendorExtensions:access_policy');
     	  if (length $aa != 0) {
	    $vradRegAccess = &vradAccessType( ($register->getChildrenByTagName('vendorExtensions:access_policy'))[0]->getFirstChild->getData() );
	  }
	}
	if (length $aa == 0) {
	  &log("Warning: Regiser $regname - no access policy was defined. Defining as read-write.\n");
	}


	my $vradRegHdlPath       = ($register->getElementsByTagName('vendorExtensions:hdl_path'));
	if (length $vradRegHdlPath != 0) {
	  $vradRegHdlPath       = ($register->getElementsByTagName('vendorExtensions:hdl_path'))[0]->getFirstChild->getData();
	}

	my $vradRegCov = 'cov'; ## default coverage mode
	
	my $reg_cov = $register->getChildrenByTagName('vendorExtensions:collect_coverage');
	if (length $reg_cov != 0) {
	  $vradRegCov = &vradCoverOption( ($register->getChildrenByTagName('vendorExtensions:collect_coverage'))[0]->getFirstChild->getData() );
          }
 
	## Do Access type override if desired:
        if (exists $access_overrides{$regpath}) {
          my $newaccess = $access_overrides{$regpath};
          &log("Overriding access type '$vradRegAccess' with user-sepcified value '$newaccess' for register $regpath\n");
          $vradRegAccess = $newaccess;
          $access_override_count++;
        }
        my $vradRegSize   = ($register->getElementsByTagName('spirit:size'))[0]->getFirstChild->getData();
	$vradFieldType = join('', 'uint (bits : ',  $vradRegSize, ')');
	$vradFieldType = lc($vradFieldType);
        my $vradRegReset;
        my @resetvals = ($register->getElementsByTagName('spirit:reset'));


        if (@resetvals == 0) {
          &log("Warning: register $regname has no reset element defined - assuming zeroes\n");
          $vradRegReset = "0x00";
        } else {
          $vradRegReset = ($resetvals[0]->getElementsByTagName('spirit:value'))[0]->getFirstChild->getData();
        }


        my %fieldhash;
        my @fields = $register->getElementsByTagName('spirit:field');
        if (@fields == 0) {
          $fieldhash{0} = {
            'name'        => 'data',
	    'type'        => $vradFieldType,
	    'access'      => $vradRegAccess,
            'bitOffset'   => 0,
            'bitWidth'    => $vradRegSize,
            'reset'       => $vradRegReset,
            'automatic'   => 1,
            'description' => "No fields defined in the XML, defining one field, named 'data'",
            'coverage'    => $vradRegCov
         };

        }

	## Clean enum list from previous register
	@allEnums = @emptyEnums;

        FIELDS : foreach my $field (@fields) {
          my $fieldname = ($field->getElementsByTagName('spirit:name'))[0]->getFirstChild->getData();
          my $vradFieldName = $keepcase ? $fieldname : uc($fieldname);

	  ###$vradFieldName = join( '', $vradRegFileKind,  $vradFieldName) if defined $a_prefix;

	  my $vradFieldAccess = $vradRegAccess;

	  my $ff =  $field->getElementsByTagName('spirit:access');
	  if (length $ff != 0) {
	    $vradFieldAccess = &vradAccessType( ($field->getElementsByTagName('spirit:access'))[0]->getFirstChild->getData() );
	  } else {
	  $ff = $field->getElementsByTagName('vendorExtensions:access_policy');
     	  if (length $ff != 0) {
	    $vradFieldAccess = &vradAccessType(($field->getElementsByTagName('vendorExtensions:access_policy'))[0]->getFirstChild->getData() );
	  }
	}

	  my $vradRegFieldDescF = ($field->getChildrenByTagName('spirit:description'));

          my $vradFieldOffset = ($field->getElementsByTagName('spirit:bitOffset'))[0]->getFirstChild->getData();
          $vradFieldWidth  = ($field->getElementsByTagName('spirit:bitWidth'))[0]->getFirstChild->getData();
	  $vradFieldType   = join('', 'uint (bits : ',  $vradFieldWidth, ')');


	  my $vradFieldReset = 0;
	  my @fldresetvals = ($field->getElementsByTagName('spirit:reset'));
	  if  (@fldresetvals == 0 ) {
	    $vradFieldReset  = &bitslice( $vradRegReset, $vradFieldWidth, $vradFieldOffset );
	  } else {
	    $vradFieldReset = ($fldresetvals[0]->getElementsByTagName('spirit:value'))[0]->getFirstChild->getData();
	  }

          my $vradFieldDescF  = ($field->getChildrenByTagName('spirit:description'));

          my $vradFieldCov = $vradRegCov;
	
	  my $ve_cov = $field->getElementsByTagName('vendorExtensions:collect_coverage');
     	  if (length $ve_cov != 0) {
	    $vradFieldCov = &vradCoverOption( ($field->getElementsByTagName('vendorExtensions:collect_coverage'))[0]->getFirstChild->getData() );
          }

          # Enumerations (ipXact1.4)
	  $vradFieldEnumVals = '';
	  $vradFieldEnum = ' ';

	  # Deprecated: this foreach (values) can be removed, replaced with the correct one - enumeratedValues
	  foreach my $enum ($field->getChildrenByTagName("spirit:values")) {
	    # Enum type
	    $vradFieldEnum = join('', $u_prefix, $regname, "_", $vradFieldName,  '_t');
	    $vradFieldType = join('', $u_prefix, $regname, "_", $vradFieldName, "_t",);

	    # Enum name
	    my $en = $enum->getChildrenByTagName("spirit:name");
	    $vradFieldEnumVals = join('', $vradFieldEnumVals, $en, ' = ' );

	    # Enum value
	    my $ev = $enum->getChildrenByTagName("spirit:value");
	    $vradFieldEnumVals = join('', $vradFieldEnumVals, $ev, ',' );

	    # Enum comment
            my $vradValuedDescF  = ($enum->getChildrenByTagName('spirit:description'));

            my $enum_has_desc = length $vradValuedDescF ;

	    $vradFieldDescF = join('', $vradFieldDescF, "\n     ", $vradValuedDescF) if $enum_has_desc > 0;

	    if ($ev =~ $vradFieldReset) {
	      $vradFieldReset = $en;
	    }
	  }
	  foreach my $enum ($field->getChildrenByTagName("spirit:enumeratedValues")) {
	    # Enum type
	    $vradFieldEnum = join('', $u_prefix, $regname, "_", $vradFieldName,  '_t');
	    $vradFieldType = join('', $u_prefix, $regname, "_", $vradFieldName, "_t",);

	    # Enum name
	    my $en = $enum->getChildrenByTagName("spirit:name");
	    $vradFieldEnumVals = join('', $vradFieldEnumVals, $en, ' = ' );

	    # Enum value
	    my $ev = $enum->getChildrenByTagName("spirit:value");
	    $vradFieldEnumVals = join('', $vradFieldEnumVals, $ev, ',' );

	    # Enum comment
            my $vradValuedDescF  = ($enum->getChildrenByTagName('spirit:description'));

            my $enum_has_desc = length $vradValuedDescF ;

	    $vradFieldDescF = join('', $vradFieldDescF, "\n     ", $vradValuedDescF) if $enum_has_desc > 0;

	    if ($ev =~ $vradFieldReset) {
	      $vradFieldReset = $en;
	    }
	  }

	  ## make the enum definition string - <type> : [values] (bits : width)
	  $vradFieldEnum = lc($vradFieldEnum);
	  $vradFieldType = lc($vradFieldType);
	  $vradFieldEnumVals = substr($vradFieldEnumVals, 0, -1);
	  $vradFieldEnumVals = &convert_to_legal_e($vradFieldEnumVals);

	  $vradFieldEnum = &convert_to_legal_e($vradFieldEnum);
	
	  if  ($vradFieldEnum !~ ' ') {
	    $vradFieldEnum = join('',  $vradFieldEnum, ' : [', $vradFieldEnumVals, '] (bits : ', $vradFieldWidth, ')');

	    push @allEnums,  $vradFieldEnum;
	  };

	  $path = "$regpath/$fieldname";

          ## Do Access type override if desired:
          if (exists $access_overrides{$path}) {
            my $newaccess = $access_overrides{$path};
            &log("Overriding access type '$vradFieldAccess' with user-sepcified value '$newaccess' for field $path\n");
            $vradFieldAccess = $newaccess;
            $access_override_count++;
          }


           ## Sort the fields by offset

          $fieldhash{$vradFieldOffset} = {
            'name'        => $fieldname,
            'type'        => $vradFieldType,
            'access'      => $vradFieldAccess,
            'bitOffset'   => $vradFieldOffset,
            'bitWidth'    => $vradFieldWidth,
            'reset'       => $vradFieldReset,
            'automatic'   => 0,
            'description' => $vradFieldDescF,
            'coverage'    => $vradFieldCov
          };
          &log("field = $path\n") if $debug;
        }


        ## Fill in any gaps between defined fields with reserved fields

        my ($last_msb, $last_lsb, $num_reserved) = (0,0,0);
	foreach my $field (sort numerically keys %fieldhash) {
          my $vradFieldOffset = $fieldhash{$field}->{'bitOffset'};
	  if ($last_msb != $vradFieldOffset) {
	    $vradFieldType = join('', 'uint (bits : ',  $vradFieldOffset - $last_msb, ')');
	    $vradFieldType = lc($vradFieldType);
            &log("GAP: last_msb = $last_msb, bitOffset = ".$vradFieldOffset."\n") if $debug;
            $fieldhash{$last_msb} = {
              'name'        => "reserved_".$num_reserved++,
	      'type'        => $vradFieldType,
              'access'      => 'OFF',
              'bitOffset'   => $last_msb,
              'bitWidth'    => $vradFieldOffset - $last_msb,
              'reset'       => &bitslice( $vradRegReset, $vradFieldOffset - $last_msb, $last_msb ),
              'description' => "Automatically added to fill undeclared bits",
              'coverage'    => 'cov_none',
              'automatic'   => 1
            };
            $numrsvdfld++;
	  }
          $last_lsb = $fieldhash{$field}->{'bitOffset'};
          $last_msb = $fieldhash{$field}->{'bitWidth'} + $last_lsb;
        }


        if ( $last_msb != $vradRegSize) {
          ## Add any top-padding bits to complete the register size
	  $vradFieldType = join('', 'uint (bits : ', $vradRegSize - $last_msb, ')');
	  $vradFieldType = lc($vradFieldType);
          $fieldhash{$last_msb} = {
            'name'      => "reserved_".$num_reserved++,
	    'type'      => $vradFieldType,
            'access'    => 'OFF',
            'bitOffset' => $last_msb,
            'bitWidth'  => $vradRegSize - $last_msb,
            'reset'     => &bitslice( $vradRegReset, $vradRegSize - $last_msb, $last_msb ),
            'description' => "Automatically added to fill undeclared bits",
            'coverage'    => 'cov_none',
            'automatic'   => 1
          };
          $numrsvdfld++;
        }

	## Write the new enums used by this register:
	foreach (@allEnums) {
	  print VRAD "type $_ ; \n";
	};
	print VRAD "\n";

	my $regdesc = join('', "// Description : $vradRegDescF \n");
	$regdesc =~ s/\n/\n\/\/ /g;
        my $desclen = length $regdesc;
        $regdesc = substr($regdesc, 0, $desclen-3);

        ## Dumping the register and its fields to the vr_ad file:

	&log("register = $regpath\n") if $debug;
        print VRAD "// Register    : $vradRegKind\n";
        print VRAD "// Parent      : $vradRegFileKind\n";
        print VRAD "// Offset      : $vradRegOffset\n";
        print VRAD "// Reset       : $vradRegReset\n";
        print VRAD "// Path        : $regpath\n";

	print VRAD $regdesc;

	$vradRegDescF =~ s/"//g;  ## remove ", so that can be used within append("")

	$vradRegDescF = join('', "append(\"", $vradRegDescF);
        $vradRegDescF =~ s/\n/ \",\"/g;
	$vradRegDescF = join('',  $vradRegDescF, "\")");
	print VRAD "\nreg_def $vradRegKind $vradRegFileKind $vradRegOffset {\n\n";	
	print VRAD "\n set_static_info() is also {\n";
	print VRAD "    static_info.description =   ";
	print VRAD "$vradRegDescF ; ";

	## hdl_path

	if (length $vradRegHdlPath != 0) {
	  if ($vradRegHdlPath =~ /~\//) {
	    print VRAD "\n    set_backdoor_path(\"$vradRegHdlPath\");\n";
	  } else {
	    print VRAD "\n    set_backdoor_path(\"$vradHdlPath.$vradRegHdlPath\");\n";
	  }
	}
	

	print VRAD " \n };\n\n";

        foreach my $field (reverse sort numerically keys %fieldhash) {
          my $fieldname = $fieldhash{$field}->{'name'};
	  $fieldname = &convert_to_legal_e($fieldname);

          my $fieldBitWidth = $fieldhash{$field}->{'bitWidth'};
          my $fieldBitOffset = $fieldhash{$field}->{'bitOffset'};
          $path = "$cname/$mapname/$adrname/$regname/$fieldname";

	  my $fieldCov = $fieldhash{$field}->{'coverage'};
	  if ($fieldBitWidth > 32) {
	    $fieldCov = 'cov_none';
	  }

          print VRAD "  // Field ".$fieldname.
                     " = ".$regname."[".($fieldBitWidth+$fieldBitOffset-1).
                     ":".$fieldBitOffset."]".
                     "; ".$vr_ad_access_kinds{ $fieldhash{$field}->{'access'} }.
                     "; resets to ".$fieldhash{$field}->{'reset'}.
                     "; coverage collection - ".$fieldCov."\n";

	  my $formatdesc = $fieldhash{$field}->{'description'}."\n" if ( defined $fieldhash{$field}->{'description'} );
	  my $cov_mode = "";
          if ($fieldCov !~ /cov_none/) {
            $cov_mode = " : ".$fieldhash{$field}->{'coverage'};
          }

	  my $fieldtype = $fieldhash{$field}->{'type'};
	  $fieldtype = &convert_to_legal_e_type($fieldtype);

	  my $fieldreset = $fieldhash{$field}->{'reset'};
	  $fieldreset = &convert_to_legal_e( $fieldreset );

	  $formatdesc =~ s/\n/\n  \/\/ /g;
          print VRAD "  // ".$formatdesc."\n" if ( defined $fieldhash{$field}->{'description'} );
          print VRAD " reg_fld ".$fieldname." : ".$fieldtype." : ".$fieldhash{$field}->{'access'}.
                     " : ".   $fieldreset.$cov_mode.";\n\n";
	}
          print VRAD "};\n\n";
      }
    }

    ## Having dealt with all the register files in the addressBlock, we now need to instantite the files:
    print VRAD "\n// Instantiate register files into their parent maps.\n";
    print VRAD "\nextend $vradMapKind vr_ad_map {\n";
      my $file_field_name = "reg_file_";
    foreach my $rf (@files) {
       $file_field_name = $rf->{'name'};
       $file_field_name = join('', "reg_file_", $rf->{'name'});
       $file_field_name = &convert_to_legal_e($file_field_name);

       print VRAD "  ".$file_field_name." : ".$rf->{'kind'}." vr_ad_reg_file;\n";
       print VRAD "\n  post_generate() is also {\n";
       print VRAD "    // Map register files to the right addresses in the map.\n";
       print VRAD "    add_with_offset(".$rf->{'offset'}.", ".$file_field_name.");\n";
       print VRAD "    // Reset registers at start of Specman run.\n";
       print VRAD "    ".$file_field_name.".reset();\n";
       print VRAD "  };\n\n";
     }
    print VRAD "};\n";
  }
 
}

print VRAD "'>\n";


&log("\nStatistics:\n");
&log("\tvr_ad_maps (memoryMaps)         :\t$nummaps\n");
&log("\tvr_ad_reg_files (addressBlocks) :\t$numfiles\n");
&log("\tvr_ad_regs (registers)          :\t$numregs\n");
&log("\tFiltered registers              :\t$skipregcount\n") if $skipregcount > 0;
&log("\tReserved fields added           :\t$numrsvdfld\n") if $numrsvdfld > 0;
&log("\tRegisters with access overrides :\t$access_override_count\n") if $access_override_count > 0;
print "\n";
&log("\nWrote the registers model file, '$vradfile' \n");

&dump_test() unless defined $notest;


#Tk::MainLoop() if $gui;
exit;



## Used for sorting numerically
sub numerically { $a <=> $b; }

sub syntax {
  print <<EOF;
Converts IP-XACT XML data into an e Memory and Register Model, based on the UVM vr_ad.
Usage example:
  $SCRIPTNAME -xml dmac.xml

Arguments:
<

  -i	 <i file>        : Specify the input XML / Spirit file name

  -o                     : Specify the output e file.
			   Default : "generate_regs.e"

  -user_prefix <prefix>  : Add the required prefix to all generated register, memory, 
                           map and register files names.
                           Default: no prefix

  -auto_prefix <prefix>  : Add prefix to generated registers
                           each register name is prefixed by its container name.
                           Use this if you have namespace clashes between IP blocks define in same XML.
                           Default: no prefix

  -keep_case             : Preserve the case of the names 
                           Default: capitalize 

  -regfilter <regexp>    : Use <regexp> as a Perl pattern match to filter out registers.
                           Useful for some IPs with lots of reserved registers (e.g. DW).

  -no_test               : Do not create the sample test file

  -debug                 : Turn on the debugging printouts

  -help                  : Prints this message and exits.


Please refer to the PACKAGE_README.txt for more details

EOF
exit;
}

sub convert_to_legal_e {
  $_[0] =~ s/:/_/g;
  $_[0] =~ s/-/_/g;
  $_[0] =~ s/\./_/g;
  $_[0] =~ s/___/__/g;
  $_[0] =~ s/___/__/g;
  $_[0] =~ s/___/__/g;

  return $_[0];
};

sub convert_to_legal_e_type {
  $_[0] =~ s/-/__/g;
  $_[0] =~ s/\./_/g;
  $_[0] =~ s/___/__/g;
  $_[0] =~ s/___/__/g;
  $_[0] =~ s/___/__/g;

  return $_[0];
};

sub vradAccessType {

  ## Translates IP-XACT access types to vr_ad ones
  my $fromxml = shift;
  $fromxml eq 'read-only'  && return 'R';
  $fromxml eq 'read-write' && return 'RW';
  $fromxml eq 'read-writeOnce' && return 'RWo';
  $fromxml eq 'write-only' && return 'W';
  $fromxml eq 'writeOnce' && return 'Wo';

  ## VendorExtensions access types
  $fromxml eq 'RW' && return 'RW';
  $fromxml eq 'R' && return 'R';
  $fromxml eq 'W' && return 'W';
  $fromxml eq 'RW1C' && return 'RW1C';
  $fromxml eq 'RC' && return 'RC';
  $fromxml eq 'RW1S' && return 'RW1S';
  $fromxml eq 'W1T' && return 'W1T';
  $fromxml eq 'RWonce' && return 'RWo';
  $fromxml eq 'RWo' && return 'RWo';
  $fromxml eq 'Wonce' && return 'Wo';
  $fromxml eq 'Wo' && return 'Wo';
  $fromxml eq 'USER' && return 'UM';
  $fromxml eq 'UM' && return 'UM';
  $fromxml eq 'OFF' && return 'OFF';


  &log("Warning: IP-XACT access type '$fromxml' is not known by ipxact2vrad. Assuming it it is a user defined policy \n");
  return  $fromxml;
}
sub vradCoverOption {

  ## Translates IP-XACT cover option types to vr_ad ones
  my $fromxml = shift;
  

  ## VendorExtensions coverage collection options
  $fromxml eq 'cov' && return 'cov';
  $fromxml eq 'cov_rw' && return 'cov_rw';
  $fromxml eq 'cov_r' && return 'cov_r';
  $fromxml eq 'cov_w' && return 'cov_w';
  $fromxml eq 'cov_none' && return 'cov_none';

  &log("Warning: IP-XACT (vendor extension) of coverage collection '$fromxml' is not supported and has been implemented as cov.\n");
  return 'cov';
}




sub bitslice {
  ## Returns a number corresponding to the bit-slice of the input data
  my ($data, $width, $offset) = @_;
  my $width_copy = $width;
  my $mask = 0;
  $data = hex($data) if $data =~ /0x/;
  $mask = (($mask << 1) + 1) while ($width_copy-- > 0);
  &log("bitslice($data, $width, $offset) = $mask\n") if $debug;
  return ($data >> $offset) & $mask;
}

sub log {
  print @_;
  print LOG @_;
}

sub dump_test {
  open(TEST, '>', 'test.e') or die "Cannot create file 'test.e'\n";
  print TEST "// To use this file:\n// specview -p \"load test \"\n";
  print TEST "<'\nimport $vradfile;\nextend sys {\n";
  foreach (@allmaps) {
    print TEST "    ".$_."_addr_map : $_ vr_ad_map;\n";
  };
 
  print TEST "};\n'>\n";
  &log("Wrote an example instantiation, in file 'test.e'\n");
}

sub check_legal_vrad_access_kind {
  my $kind = shift;
  die "Error: illegal access kind '$kind' is not supported by vr_ad\n" unless exists $vr_ad_access_kinds{$kind};
}

sub read_access_file {
  my $file = shift;
  open(AFILE,'<',$file) or die "Cannot read the access overrides file '$file'\n";
  my $line;
  while ($line=<AFILE>) {
    chomp $line;
    $line =~ s/#.*//;           # remove comments
    next if ($line =~ /^\s*$/); # skip blank or comment lines
    if ($line =~ /(\S+)\s*=\s*(\w+)/) {
      my ($instance, $access) = ($1, $2);
      &log("Warning: redefining access override for instance '$instance'\n") if (exists $access_overrides{$instance});
      &check_legal_vrad_access_kind($access);
      $access_overrides{$instance} = $access;
      &log("Access policy overide: '$instance' new access is '$access', as defined in the access file \n");
    } else {
      die "Error in format of access file line:\n$line\nExpected a pattern like: 'xdmac/int_status = RW1C'\n";
    }
  } 
  close AFILE;
}
