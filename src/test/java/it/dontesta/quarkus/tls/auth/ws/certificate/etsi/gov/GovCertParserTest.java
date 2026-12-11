/*
 * Copyright (c) 2024 Antonio Musarra's Blog.
 * SPDX-License-Identifier: MIT
 */

package it.dontesta.quarkus.tls.auth.ws.certificate.etsi.gov;

import io.quarkus.test.junit.QuarkusTest;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import java.util.Base64;
import org.jboss.logging.Logger;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;

@QuarkusTest
class GovCertParserTest {

  @Mock
  Logger log;

  @InjectMocks
  GovCertificateParser govCertificateParser;

  @BeforeEach
  void setUp() {
    MockitoAnnotations.openMocks(this);
  }

  @Test
  void parseValidCertificate() {
    String validXml = "<Certificates><X509Certificate>MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA...</X509Certificate></Certificates>";
    govCertificateParser.parseAndSaveCerts(validXml);
    // Add assertions to verify the certificate was parsed and saved correctly
  }

  @Test
  void parseInvalidCertificate() {
    String invalidXml = "<Certificates><X509Certificate>INVALID_CERTIFICATE</X509Certificate></Certificates>";
    govCertificateParser.parseAndSaveCerts(invalidXml);
    // Add assertions to verify the error handling for invalid certificate
  }

  @Test
  void parseCertificateWithMissingFields() {
    String missingFieldsXml = "<Certificates></Certificates>";
    govCertificateParser.parseAndSaveCerts(missingFieldsXml);
    // Add assertions to verify the handling of missing fields
  }

  @Test
  void parseCertificateWithInvalidSignature() {
    String invalidSignatureXml = "<Certificates><X509Certificate>MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA...INVALID</X509Certificate></Certificates>";
    govCertificateParser.parseAndSaveCerts(invalidSignatureXml);
    // Add assertions to verify the handling of invalid signature
  }

  @Test
  void parseCertificateWithExpiredDate() {
    String expiredDateXml = "<Certificates><X509Certificate>MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA...EXPIRED</X509Certificate></Certificates>";
    govCertificateParser.parseAndSaveCerts(expiredDateXml);
    // Add assertions to verify the handling of expired certificate
  }

  @Test
  void parseNamespacedTslAndSaveRecognizedCertificate() throws Exception {
    CertificateFactory certificateFactory = CertificateFactory.getInstance("X.509");
    X509Certificate certificate;
    try (InputStream certificateStream = getClass().getClassLoader()
        .getResourceAsStream("certs/ca_cert.pem")) {
      assertNotNull(certificateStream);
      certificate = (X509Certificate) certificateFactory.generateCertificate(certificateStream);
    }

    String certificateBase64 = Base64.getEncoder().encodeToString(certificate.getEncoded());
    String xml = """
        <TrustServiceStatusList xmlns="http://uri.etsi.org/02231/v2#">
          <ServiceInformation>
            <ServiceTypeIdentifier>http://uri.etsi.org/TrstSvc/Svctype/IdV</ServiceTypeIdentifier>
            <ServiceStatus>http://uri.etsi.org/TrstSvc/TrustedList/Svcstatus/recognisedatnationallevel</ServiceStatus>
            <ServiceDigitalIdentity>
              <DigitalId><X509Certificate>%s</X509Certificate></DigitalId>
            </ServiceDigitalIdentity>
          </ServiceInformation>
        </TrustServiceStatusList>
        """.formatted(certificateBase64);

    govCertificateParser.parseAndSaveCerts(xml);

    try (var files = Files.list(Path.of(govCertificateParser.getOutputPath()))) {
      assertEquals(1, files.filter(path -> path.toString().endsWith(".pem")).count());
    }
  }
}