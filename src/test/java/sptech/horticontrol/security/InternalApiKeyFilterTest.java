package sptech.horticontrol.security;

import jakarta.servlet.FilterChain;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.*;

class InternalApiKeyFilterTest {

    @Test
    void deveBloquearCom401QuandoChaveInternaAusente() throws Exception {
        InternalApiKeyFilter filter = new InternalApiKeyFilter("chave-interna-prod-horticontrol");
        MockHttpServletRequest request = new MockHttpServletRequest("GET", "/internal/pedidos");
        MockHttpServletResponse response = new MockHttpServletResponse();
        FilterChain chain = mock(FilterChain.class);

        filter.doFilter(request, response, chain);

        assertEquals(401, response.getStatus());
        verifyNoInteractions(chain);
    }

    @Test
    void deveBloquearCom401QuandoChaveInternaDivergente() throws Exception {
        InternalApiKeyFilter filter = new InternalApiKeyFilter("chave-interna-prod-horticontrol");
        MockHttpServletRequest request = new MockHttpServletRequest("GET", "/internal/pedidos");
        request.addHeader(InternalApiKeyFilter.CABECALHO_CHAVE_INTERNA, "chave-interna-dev-horticontrol");
        MockHttpServletResponse response = new MockHttpServletResponse();
        FilterChain chain = mock(FilterChain.class);

        filter.doFilter(request, response, chain);

        assertEquals(401, response.getStatus());
        verifyNoInteractions(chain);
    }

    @Test
    void devePermitirRotaInternaQuandoChaveConfere() throws Exception {
        InternalApiKeyFilter filter = new InternalApiKeyFilter("chave-interna-prod-horticontrol");
        MockHttpServletRequest request = new MockHttpServletRequest("GET", "/internal/pedidos");
        request.addHeader(InternalApiKeyFilter.CABECALHO_CHAVE_INTERNA, "chave-interna-prod-horticontrol");
        MockHttpServletResponse response = new MockHttpServletResponse();
        FilterChain chain = mock(FilterChain.class);

        filter.doFilter(request, response, chain);

        assertEquals(200, response.getStatus());
        verify(chain, times(1)).doFilter(request, response);
    }

    @Test
    void naoDeveInterceptarRotasComunsForaDeInternal() throws Exception {
        InternalApiKeyFilter filter = new InternalApiKeyFilter("chave-interna-prod-horticontrol");
        MockHttpServletRequest request = new MockHttpServletRequest("GET", "/pedidos/ativos");
        MockHttpServletResponse response = new MockHttpServletResponse();
        FilterChain chain = mock(FilterChain.class);

        filter.doFilter(request, response, chain);

        assertEquals(200, response.getStatus());
        verify(chain, times(1)).doFilter(request, response);
    }
}
